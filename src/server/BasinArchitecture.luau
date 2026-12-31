--!strict
-- The pool shell is cosmetic. Its side galleries and pipes must never make
-- a dry route past the locks or block the server's downward water rays.
local Channels = require(script.Parent.Channels)
local V, CF, turn = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local tile, light = Enum.Material.CeramicTiles, Enum.Material.Neon
local night, steel = rgb(14, 34, 51), rgb(54, 93, 113)
local copper, seawater = rgb(203, 118, 58), rgb(30, 112, 129)
local sides = { -1, 1 }
local half = Channels.halfWidth
local halfPi = math.pi / 2
local colors = {
	rgb(90, 250, 223), -- launch
	rgb(255, 193, 88), -- boiler
	rgb(113, 208, 255), -- gauges
	rgb(255, 142, 99), -- gates
	rgb(129, 255, 202), -- intake
	rgb(255, 165, 86), -- deep spillway
}
local walls = {
	rgb(193, 230, 226),
	rgb(168, 191, 186),
	rgb(117, 181, 198),
	rgb(84, 132, 154),
	rgb(63, 142, 145),
	rgb(44, 71, 103),
}

type PartMaker = (string, Vector3, Vector3 | CFrame, Color3, Enum.Material?, boolean?) -> Part
type Lettering = (BasePart, string, Color3, boolean?) -> ()

local BasinArchitecture = {}

function BasinArchitecture.build(make: PartMaker, lettering: Lettering)
	local function part(
		name: string,
		size: Vector3,
		at: Vector3 | CFrame,
		color: Color3,
		material: Enum.Material?
	): Part
		return make(name, size, at, color, material, false)
	end
	local function cylinder(
		name: string,
		at: CFrame,
		d: number,
		length: number,
		color: Color3,
		material: Enum.Material?
	)
		local p = part(name, V(length, d, d), at, color, material)
		p.Shape = Enum.PartType.Cylinder
	end

	-- The local x axis runs through the casing. The shaft and fins read both
	-- as a hanging intake above the crossing and as a wall turbine.
	local function turbine(basis: CFrame, radius: number, accent: Color3)
		local function hub(offset: number, k: number, shade: Color3, material: Enum.Material?)
			cylinder("Intake", basis * CF(offset, 0, 0), 2 * radius * k, 1, shade, material)
		end
		hub(0, 1, steel)
		hub(0.45, 0.94, accent, light)
		hub(0.65, 0.91, night)
		for i = 1, 9 do
			local root = basis * turn(i * math.pi * 2 / 9, 0, 0)
			local vane = root * CF(1.12, radius * 0.54, 0) * turn(0.35, 0, 0)
			part("Impeller", V(0.55, radius * 0.62, radius * 0.16), vane, seawater)
		end
		hub(1.38, 0.28, copper)
		hub(1.56, 0.18, steel)
		hub(1.68, 0.08, accent, light)
	end

	local function chevrons(x: number, z: number, side: number, accent: Color3)
		part("EnamelSign", V(0.4, 7.8, 16), V(x, 6.2, z), night)
		for _, offset in { -4, 0, 4 } do
			for _, direction in sides do
				-- Each pair meets at decreasing world Z, on either bank.
				part(
					"Forward",
					V(0.26, 1, 4.05),
					CF(x - side * 0.23, 6.2 + direction * 1.19, z + offset)
						* turn(-direction * 0.79, 0, 0),
					accent,
					light
				)
			end
		end
	end

	-- A continuous tiled envelope closes the ends, even behind the gate.
	local last = Channels.archive + 61
	local midpoint, length = (15 - last) / 2, last + 15
	part("Vault", V(half * 2 + 4, 2, length), V(0, 36, midpoint), night)
	for _, z in { 16, -last - 1 } do
		part("HeadWall", V(half * 2 + 4, 42, 2), V(0, 15, z), steel, tile)
		part("UpperLight", V(half * 2, 0.35, 2.25), V(0, 25, z), colors[1], light)
	end
	for _, s in sides do
		part("ServiceGallery", V(1, 16, length), V((half + 0.5) * s, 27, midpoint), steel)
		part("Datum", V(0.65, 2.2, length), V((half - 0.3) * s, 0.4, midpoint), seawater, tile)
		cylinder(
			"ReturnPipe",
			CF((half - 0.85) * s, 16.5, midpoint) * turn(0, halfPi, 0),
			1.65,
			length,
			copper
		)
		-- Repeated overhead glazing across a shadowed ceiling, open in the middle
		-- of the final pools to frame their mechanisms.
		part(
			"Clerestory",
			V(8, 0.45, length),
			V(38 * s, 34.75, midpoint),
			rgb(155, 214, 239),
			light
		)
	end
	local start = -15
	for i, basin in Channels.bounds do
		local nextBasin = Channels.bounds[i + 1]
		local finish = if nextBasin then (basin.far + nextBasin.near) / 2 else last
		local depth = finish - start
		local middle = -(start + finish) / 2
		local accent = colors[i]
		for _, s in sides do
			local x = half * s
			part("PoolTiles", V(2, 25, depth), V(x + s, 6.5, middle), walls[i], tile)
			part("Cove", V(0.6, 0.36, depth), V(x - 0.3 * s, 12.3, middle), accent, light)
			part("Lintel", V(3.8, 2, depth), V(x - 1.8 * s, 20, middle), night)
		end
		-- A paired bay here is about forty studs wide. Backlit arrows sit
		-- between ribs, never sticking out over the play space.
		local bays = math.max(2, math.round(depth / 40))
		local pitch = depth / bays
		for j = 1, bays do
			local z = -start - pitch * (j - 1)
			part("RoofTruss", V(2 * half, 2, 2), V(0, 33, z), steel)
			local strip = part("StripLight", V(30, 0.3, 1.2), V(0, 31.91, z), accent, light)
			local wash = Instance.new("SurfaceLight")
			wash.Face = Enum.NormalId.Bottom
			wash.Color = accent:Lerp(rgb(231, 249, 255), 0.65)
			wash.Angle = 102
			wash.Range = 51
			wash.Brightness = 1.05
			wash.Shadows = false
			wash.Parent = strip
			for _, s in sides do
				local x = (half - 2) * s
				part("Riser", V(3.5, 39, 3.5), V(x, 15.5, z), night)
				part("Bracket", V(2, 23, 3.5), CF(x - s * 6.9, 26, z) * turn(s * 0.85, 0, 0), steel)
				part("Indicator", V(0.22, 12, 0.7), V(x - s * 1.8, 6, z), accent, light)
				local center = z - pitch * 0.5
				part(
					"GalleryGlass",
					V(0.5, 7, pitch - 5),
					V((half - 0.35) * s, 26, center),
					rgb(92, 162, 184),
					light
				)
				chevrons((half - 0.25) * s, center, s, accent)
			end
		end
		start = finish

		if i <= 4 then
			-- Bathhouse colonnade with a warm or cool band keyed to each pier.
			for _, s in sides do
				local x = (if i % 2 == 0 then 32 else 38) * s
				local z = -(basin.near + basin.far) / 2
				part("Pillar", V(8, 39, 8), V(x, 15.5, z), walls[i], tile)
				part("Stripe", V(8.2, 3, 8.2), V(x, 1, z), seawater, tile)
				part("FootLight", V(8.3, 0.25, 8.3), V(x, 2.5, z), accent, light)
				part("Capital", V(9.5, 3, 9.5), V(x, 23, z), night)
				local plate = part("BasinID", V(7.85, 8, 0.5), V(x, 10, z + 4.2), night)
				lettering(plate, string.format("%02d", i), accent)
				-- Mount a second set of arrows on the inner colonnade where
				-- they are readable from the introductory jumping lanes.
				chevrons(x - 4.23 * s, z, s, accent)
				if i == 2 then
					for k = 0, 2 do
						local center = V((44 + k * 5) * s, 7, z - 6 * k)
						cylinder("Accumulator", CF(center) * turn(0, 0, halfPi), 4.2, 24, copper)
						cylinder("Jacket", CF(center) * turn(0, 0, halfPi), 4.5, 8, steel)
						cylinder(
							"Band",
							CF(center + V(0, 4, 0)) * turn(0, 0, halfPi),
							4.6,
							0.5,
							accent,
							light
						)
					end
				elseif i == 3 then
					turbine(CF(x + 12 * s, 10, z) * turn(0, -halfPi, 0), 10, accent)
				elseif i == 4 then
					for k = 0, 4 do
						local pose = CF((40 + k * 4.5) * s, 10, z + 3 * k) * turn(0, 0.58 * s, 0)
						part("Baffle", V(4, 29, 1.2), pose, steel)
						part("Reflector", V(4, 1.2, 1.4), pose * CF(0, 1.5, 0), accent, light)
					end
				end
			end
		elseif i == 5 then
			-- The intake is above the shortcut, high enough to stay clear of
			-- the camera and of the hunters. Two satellite turbines flank it.
			local z = -(basin.near + basin.far) / 2
			turbine(CF(0, 23, z) * turn(0, 0, -halfPi), 24, accent)
			cylinder("Inlet", CF(0, 29, z) * turn(0, 0, halfPi), 42, 11, steel)
			for _, s in sides do
				turbine(
					CF((half - 4) * s, 19, z - 47) * turn(0, if s > 0 then math.pi else 0, 0),
					14,
					accent
				)
				part("IntakeBracket", V(4, 26, 28), V((half - 2) * s, 19, z - 47), night)
				-- Hoisted above the player and well outside the jump lanes.
				for j = -1, 1 do
					local at = CF((half - 6) * s, 9, z + 42 * j) * turn(0, 0, halfPi)
					cylinder("Feed", at, 6, 29, steel)
					cylinder("FeedBand", at, 6.4, 1.6, copper)
					cylinder("FeedLight", at * CF(-4, 0, 0), 6.35, 0.54, accent, light)
				end
			end
		elseif i == 6 then
			-- Ribbed flood tunnel. The central span remains clear all the way
			-- into the archive. Amber reflections frame the final turns.
			for k = 0, 3 do
				local z = -basin.near - 18 - (basin.far - basin.near - 36) * k / 3
				part("SluiceBeam", V(77, 4, 4), V(0, 26, z), steel)
				part("SluiceLine", V(76, 0.45, 4.1), V(0, 24, z), accent, light)
				for _, s in sides do
					local hinge = CF((half - 6) * s, 6, z)
					part("SluiceWall", V(4, 22, 5), hinge, steel)
					part("Dash", V(0.6, 14, 1.1), hinge * CF(-2 * s, 0, 0), accent, light)
					local arch = CF(47 * s, 20, z) * turn(0, 0, s * 0.98)
					part("SluiceArch", V(4, 25, 4), arch, steel)
					part("Dash", V(0.6, 24, 4.1), arch * CF(-2 * s, 0, 0), accent, light)
				end
			end
		end
	end
end

return BasinArchitecture
