--!strict
-- Each node is one real landing. Shared nodes at forks own one arrow per exit.
local Channels = require(script.Parent.Channels)
local Passages = {}
type Kind = "high" | "low" | "fragile" | "pier"
type Node = { x: number, d: number, kind: Kind, links: { Node } }
type Arrow = (Vector3, Vector3, number, Color3, BasePart?) -> ()
local V, rgb = Vector3.new, Color3.fromRGB
local mint, cyan, honey = rgb(91, 255, 225), rgb(86, 196, 255), rgb(255, 188, 85)
local tile, grout, lagoon = rgb(218, 238, 236), rgb(95, 146, 156), rgb(12, 177, 184)

local function layout(): { Node }
	local nodes: { Node } = {}
	local function node(x: number, depth: number, kind: Kind?): Node
		local n: Node = { x = x, d = depth, kind = kind or "high", links = {} }
		table.insert(nodes, n)
		return n
	end
	local function path(...: Node)
		local last: Node? = nil
		for _, n in { ... } do
			if last then
				table.insert(last.links, n)
			end
			last = n
		end
	end
	local function launch(index: number, x: number): Node
		return node(x, Channels.bounds[index].near - 5, "pier")
	end
	local function exit(index: number, x: number): Node
		return node(x, Channels.bounds[index].far + 4, "pier")
	end
	local split = node(0, 39)
	path(launch(1, 0), split)
	local crossing = node(0, 128)
	local gauge, last = node(0, 178), node(0, 220)
	path(launch(3, 0), gauge)
	path(last, exit(3, 0))
	local locks, step, endLock = node(0, 250), node(0, 272), node(0, 292)
	path(launch(4, 0), locks)
	path(endLock, exit(4, 0))
	for _, s in { -1, 1 } do
		path(split, node(s * 6, 50.5), node(s * 11, 62.5), node(s * 6, 74), exit(1, 0))
		local a, b = node(s * 10, 117, "fragile"), node(s * 9, 139, "fragile")
		path(
			launch(2, 5 * s),
			node(s * 5, 106),
			a,
			node(s * 14, 128),
			b,
			node(s * 5, 148),
			exit(2, 0)
		)
		path(a, crossing, b)
		local lower: Kind = if s > 0 then "low" else "high"
		path(gauge, node(s * 6, 189, lower), node(s * 11, 200), node(s * 6, 211, lower), last)
		path(locks, node(s * 6, 261, if s > 0 then "fragile" else "low"), step)
		path(step, node(s * 6, 283, if s < 0 then "fragile" else "low"), endLock)
	end

	-- Channel 5. A short flooded causeway threads two halves of a filter ring.
	-- The longer perimeter is navigable even at high tide, on either side.
	local first, finish = node(0, 322), node(0, 464)
	path(launch(5, 0), first)
	path(finish, exit(5, 0))
	local middle = node(0, 393)
	for _, s in { -1, 1 } do
		local inlet, outlet = node(s * 6, 332), node(s * 6, 454)
		local elbow1, elbow2 = node(s * 24, 350), node(s * 24, 436)
		path(first, inlet, node(s * 15, 341), elbow1)
		path(
			elbow1,
			node(s * 32, 358),
			node(s * 40, 366, "fragile"),
			node(s * 46, 374),
			node(s * 46, 384),
			node(s * 46, 394),
			node(s * 46, 404, "fragile"),
			node(s * 46, 414),
			node(s * 40, 422),
			node(s * 32, 429),
			elbow2
		)
		path(elbow2, node(s * 15, 445), outlet, finish)
		-- Access the central rest island from the rim, or turn out when water rises.
		path(elbow1, node(s * 18, 360, "low"), node(s * 12, 370), node(s * 6, 381, "low"), middle)
		path(middle, node(s * 6, 404, "low"), node(s * 12, 415), node(s * 18, 426, "low"), elbow2)
	end

	-- Channel 6. Two sets of locks with short lateral jumps. Change sides at
	-- the dry bridge, commit to the far ledges, or time the low spillways.
	local fork, bridge, join = node(0, 496), node(0, 578), node(0, 660)
	path(launch(6, 0), fork)
	path(join, exit(6, 0))
	for _, s in { -1, 1 } do
		local a, b = node(s * 15, 515), node(s * 15, 559)
		path(fork, node(s * 6, 506), a)
		path(
			a,
			node(s * 26, 519),
			node(s * 36, 524, "fragile"),
			node(s * 43, 532),
			node(s * 43, 542),
			node(s * 36, 550),
			node(s * 26, 555, "fragile"),
			b
		)
		path(a, node(s * 9, 526, "low"), node(s * 9, 537), node(s * 9, 548, "low"), b)
		path(b, node(s * 6, 568), bridge)

		local c, d = node(s * 15, 597), node(s * 15, 641)
		path(bridge, node(s * 6, 588), c)
		path(
			c,
			node(s * 26, 601, "fragile"),
			node(s * 36, 606),
			node(s * 43, 614),
			node(s * 43, 624, "fragile"),
			node(s * 36, 632),
			node(s * 26, 637),
			d
		)
		path(c, node(s * 9, 608, "low"), node(s * 9, 619, "fragile"), node(s * 9, 630, "low"), d)
		path(d, node(s * 6, 650), join)
	end
	return nodes
end

function Passages.build(world: Model, fragile: { BasePart }, arrow: Arrow)
	local function part(
		name: string,
		size: Vector3,
		position: Vector3,
		color: Color3,
		material: Enum.Material,
		solid: boolean
	): Part
		local p = Instance.new("Part")
		p.Name, p.Size, p.Position = name, size, position
		p.Color, p.Material = color, material
		p.Anchored = true
		p.CanCollide, p.CanTouch, p.CanQuery = solid, false, solid
		p.CastShadow = solid
		p.Parent = world
		return p
	end

	for _, n in layout() do
		local low = n.kind == "low"
		local top = V(n.x, if low then -0.85 else 0, -n.d)
		local carrier: Part? = nil
		if n.kind == "fragile" then
			local plate = part(
				"Breakaway",
				V(8, 1, 7),
				top - V(0, 0.5, 0),
				rgb(215, 122, 46),
				Enum.Material.DiamondPlate,
				true
			)
			table.insert(fragile, plate)
			carrier = plate
		elseif n.kind ~= "pier" then
			part(
				if low then "LowFloat" else "Float",
				V(9, 1.8, 8),
				top - V(0, 0.9, 0),
				if low then lagoon else tile,
				Enum.Material.SmoothPlastic,
				true
			)
			part(
				"LeadingEdge",
				V(8.5, 0.24, 0.19),
				top + V(0, -0.16, 4),
				if low then cyan else mint,
				Enum.Material.Neon,
				false
			)
			for _, s in { -1, 1 } do
				part(
					"Joint",
					V(0.07, 0.03, 8),
					top + V(3 * s, 0, 0),
					grout,
					Enum.Material.SmoothPlastic,
					false
				)
				part(
					"Joint",
					V(9, 0.03, 0.07),
					top + V(0, 0, 2.7 * s),
					grout,
					Enum.Material.SmoothPlastic,
					false
				)
			end
		end
		local fork = #n.links > 1
		if fork then
			table.sort(n.links, function(a: Node, b: Node)
				return a.x < b.x
			end)
		end
		for i, to in n.links do
			local tint = if to.kind == "low"
				then cyan
				elseif to.kind == "fragile" then honey
				else mint
			local origin = top + V(if fork then (i - 1.5) * 4.2 else 0, 0, 0)
			local scale = if fork then 0.61 elseif n.kind == "pier" then 1.28 else 0.94
			arrow(origin, V(to.x, 0, -to.d), scale, tint, carrier)
		end
	end
end

return Passages
