--!strict
-- 해무 관측소. High piers are at y = 0. The turquoise shortcuts sit 0.85 studs lower.
local Channels = require(script.Parent.Channels)
local Lighting = game:GetService("Lighting")
local V = Vector3.new
local CF = CFrame.new
local turn = CFrame.Angles
local rgb = Color3.fromRGB
local metal, light = Enum.Material.Metal, Enum.Material.Neon

local navy, iron, zinc = rgb(20, 39, 54), rgb(48, 79, 90), rgb(114, 148, 146)
local foam, mint, teal = rgb(228, 248, 250), rgb(91, 255, 225), rgb(21, 125, 127)
local brass, honey, rust = rgb(215, 122, 46), rgb(255, 188, 85), rgb(189, 71, 50)
local porcelain, grout, lagoon = rgb(202, 225, 224), rgb(95, 146, 156), rgb(12, 186, 184)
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
	Lighting.ClockTime = 16.6
	Lighting.Brightness = 2.25
	Lighting.Ambient = rgb(90, 113, 136)
	Lighting.OutdoorAmbient = rgb(120, 149, 166)
	Lighting.FogColor = rgb(130, 196, 220)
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

	local water = part(
		"Flood",
		V(68, 2, 380),
		V(0, Channels.low - 1, -171),
		rgb(8, 148, 227),
		Enum.Material.Glass,
		true
	)
	-- A fixed channel floor keeps characters stable. Only the visible water moves.
	local surface = water:Clone()
	surface.Name = "TideSurface"
	surface.CanCollide, surface.CanQuery, surface.CanTouch = false, false, false
	surface.Reflectance = 0.1
	surface.CastShadow = false
	surface.Parent = world
	water.Transparency = 1
	water.CastShadow = false
	barrier(V(0, 15, 15.5), V(66, 45, 1))
	barrier(V(0, 15, -359.5), V(66, 45, 1))
	barrier(V(0, 15, -14), V(66, 45, 1))
	for _, s in sides do
		barrier(V(32.5 * s, 15, -172), V(1, 45, 378))
		part("SeaWall", V(1.6, 9, 378), V(33 * s, -0.5, -172), iron, Enum.Material.Concrete)
		part(
			"CopperMain",
			V(379, 1.1, 1.1),
			CF(31.68 * s, 2, -172) * turn(0, math.pi / 2, 0),
			brass
		).Shape =
			Enum.PartType.Cylinder
		for i = 0, 14 do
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
	for _ = 1, 80 do
		local pos = V(random:NextNumber(-29, 29), -2.56, random:NextNumber(-298, -31))
		local glint = part("Ripple", V(random:NextNumber(0.7, 3.3), 0.035, 0.085), pos, mint, light)
		glint.Transparency = 0.66
		glint.Massless = true
		local joint = Instance.new("WeldConstraint")
		joint.Part0, joint.Part1 = surface, glint
		joint.Parent = glint
		glint.Anchored = false
	end

	local function deck(z: number, depth: number)
		part("Deck", V(64, 3.8, depth), V(0, -1.9, z), porcelain, Enum.Material.SmoothPlastic, true)
		for x = -28, 28, 4 do
			part("Grout", V(0.05, 0.025, depth), V(x, 0, z), grout)
		end
		for offset = 4, depth - 1, 4 do
			part("Grout", V(64, 0.025, 0.05), V(0, 0, z - depth / 2 + offset), grout)
		end
		for _, s in sides do
			part("Lip", V(64, 0.55, 0.16), V(0, -0.48, z + s * depth / 2), teal)
			part("Track", V(0.28, 0.04, depth), V(19 * s, 0.025, z), teal)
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

	for _, pos in checkpoints do
		deck(pos.Z, 16)
	end
	deck(-328.5, 61)
	arrow(V(0, 0, -8), V(0, 0, -24), 1, mint)
	arrow(V(0, 0, -26), V(0, 0, -39), 1.34, mint)
	arrow(V(0, 0, -165), V(0, 0, -178), 1.4, mint)
	arrow(V(0, 0, -237), V(0, 0, -250), 1.4, mint)
	for _, s in sides do
		arrow(V(3.7 * s, 0, -93), V(5 * s, 0, -106), 1.2, mint)
		arrow(V(5 * s, 0, -304), V(17 * s, 0, -312), 1.3, honey)
	end
	arrow(V(0, 0, -325), V(0, 0, -342), 1.3, mint)
	arrow(V(0, 0, -336), V(0, 0, -342), 1.2, mint)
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

	-- Directions are calculated from real landing centres. Teal arrows point to
	-- the low passage; amber arrows aim at a breakaway; mint marks a high float.
	local function float(
		x: number,
		z: number,
		nextX: number,
		nextZ: number,
		kind: string?,
		alternate: number?
	)
		local low, brittle = kind == "low", kind == "fragile"
		local y = if low then -0.85 else 0
		local top = V(x, y, z)
		local moving: BasePart? = nil
		if brittle then
			local plate = part(
				"Breakaway",
				V(8, 1, 7),
				top - V(0, 0.5, 0),
				brass,
				Enum.Material.DiamondPlate,
				true
			)
			table.insert(fragile, plate)
			moving = plate
		else
			part(
				if low then "LowFloat" else "Float",
				V(9, 1.8, 8),
				top - V(0, 0.9, 0),
				if low then lagoon else porcelain,
				Enum.Material.SmoothPlastic,
				true
			)
			part(
				"LeadingEdge",
				V(8.5, 0.24, 0.19),
				top + V(0, -0.16, 4),
				if low then lagoon else mint,
				light
			)
			for _, s in sides do
				part("Joint", V(0.07, 0.03, 8), top + V(3 * s, 0, 0), if low then teal else grout)
				part("Joint", V(9, 0.03, 0.07), top + V(0, 0, 2.7 * s), if low then teal else grout)
			end
		end
		local function guide(aim: number, offset: number, size: number)
			local ink = mint
			if
				nextZ == -117
				or nextZ == -139
				or (nextZ == -261 and aim > 0)
				or (nextZ == -283 and aim < 0)
			then
				ink = honey
			elseif
				(nextZ == -189 or nextZ == -211) and aim > 0
				or nextZ == -261
				or nextZ == -283
			then
				ink = rgb(86, 196, 255)
			end
			arrow(top + V(offset, 0, 0), V(aim, 0, nextZ), size, ink, moving)
		end
		if alternate then
			guide(nextX, -2.18, 0.66)
			guide(alternate, 2.18, 0.66)
		else
			guide(nextX, 0, 1)
		end
	end

	-- A mirrored introductory path, then a split chain of breakaways.
	float(0, -39, -6, -50.5, nil, 6)
	for _, s in sides do
		float(6 * s, -50.5, 11 * s, -62.5)
		float(11 * s, -62.5, 6 * s, -74)
		float(6 * s, -74, 0, -90)
		float(5 * s, -106, 10 * s, -117)
		float(10 * s, -117, 14 * s, -128, "fragile")
		float(14 * s, -128, 9 * s, -139)
		float(9 * s, -139, 5 * s, -148, "fragile")
		float(5 * s, -148, 0, -162)
	end
	float(0, -128, -9, -139, nil, 9)

	-- High ground on the left; the right-hand causeway floods with the tide.
	float(0, -178, -6, -189, nil, 6)
	for _, s in sides do
		local low = if s > 0 then "low" else nil
		float(6 * s, -189, 11 * s, -200, low)
		float(11 * s, -200, 6 * s, -211)
		float(6 * s, -211, 0, -220, low)
	end
	float(0, -220, 0, -234)

	-- Two alternating decisions. Change sides on the centre island to stay dry.
	float(0, -250, -6, -261, nil, 6)
	float(-6, -261, 0, -272, "low")
	float(6, -261, 0, -272, "fragile")
	float(0, -272, -6, -283, nil, 6)
	float(-6, -283, 0, -292, "fragile")
	float(6, -283, 0, -292, "low")
	float(0, -292, 0, -306)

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

	span(-90, "02   /   부표 정비소", "주황 발판을 밟으면 바로 뛰세요")
	span(-162, "03   /   조위 관측로", "물이 차면 왼쪽 흰 발판으로")
	span(-234, "04   /   교차 수문", "만조에는 오른쪽 먼저, 그다음 왼쪽")
	span(-301, "05   /   기록실", "관측기 네 대의 숫자를 촬영하세요")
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
	for i, point in { V(-17, 0, -312), V(-17, 0, -333), V(17, 0, -333), V(17, 0, -312) } do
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
		part("Bulkhead", V(26, 23, 3), V(x, 10, -348), navy, nil, true)
		part("DoorFrame", V(0.5, 13, 0.5), V(6.2 * s, 6, -346.42), honey, light)
		for i = 1, 5 do
			local edge = V((7.5 + 4.7 * (i - 1)) * s, 9.7, -346.27)
			part("Rib", V(0.8, 20, 0.8), edge, iron)
			part("Window", V(3.3, 7, 0.4), edge + V(2.3 * s, 2, 0), teal)
			part("Lamp", V(2.2, 0.34, 0.55), edge + V(2.3 * s, 5, 0), mint, light)
		end
		part("ExitGuide", V(0.3, 0.05, 15), V(s * 4, 0.04, -350), mint, light)
	end
	part("Lintel", V(12, 10, 3), V(0, 17, -348), navy, nil, true)
	panel("탈 출   /   EXIT", 11.8, 2.55, V(0, 13.55, -346.25), foam)
	dial(0, 19.4, -346)
	local gate = part("Gate", V(12, 12, 2.6), V(0, 6, -348), iron, Enum.Material.DiamondPlate, true)
	lettering(gate, "07", zinc)
	part("ConsoleStand", V(2.6, 2.7, 1.65), V(0, 1.35, -342), navy)
	local exit = part("Keypad", V(4.6, 2.7, 1.8), V(0, 3.31, -342), teal)
	exit.CanQuery = true
	lettering(exit, "암호 입력", foam)
	lamp(part("Socket", V(4.65, 0.21, 1.82), V(0, 4.7, -342), honey, light), honey, 13)
	part("Beyond", V(14, 13, 0.5), V(0, 6, -359), mint, light)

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
