--!strict
-- This script belongs exclusively in the test place. Never install it in a live game.
local Players = game:GetService("Players")
local Server = game:GetService("ServerScriptService"):WaitForChild("Server")
local Match = require(Server:WaitForChild("Match"))
local Channels = require(Server:WaitForChild("Channels"))
local Hunter = require(Server:WaitForChild("Hunter"))
local Course = require(Server:WaitForChild("Course"))
local map = Course.map
local session = Match.round
local v = Vector3.new

local function untilTrue(tag: string, timeout: number, predicate: () -> boolean)
	local deadline = os.clock() + timeout
	repeat
		task.wait(0.08)
		if predicate() then
			return
		end
	until os.clock() > deadline
	error("Playtest timed out: " .. tag)
end

-- Advance the server simulation in ordinary heartbeat-sized steps, even when
-- probing an exact instant such as the last frame before impact.
local function advance(pack: Hunter.Pack, seconds: number, waterY: number)
	local ticks = math.ceil(seconds / 0.05)
	for _ = 1, ticks do
		pack:step(seconds / ticks, waterY)
	end
end

local function strike(pack: Hunter.Pack, index: number, target: Vector3, waterY: number)
	local ray = pack.rays[index]
	advance(pack, 0.2, waterY)
	assert(ray.body:GetPivot().Position.Y < waterY, "patrol must stay submerged")
	assert(pack:distance(ray.pos) >= 4.8, "no collisions below the surface")
	assert(pack:noise(target, false) and ray.mode == "hunt", "hear a splash in own channel")
	for _, other in pack.rays do
		assert(other == ray or other.mode ~= "hunt", "no cross-channel pursuit")
	end
	assert(ray.travel <= 1.3, "dash duration")
	advance(pack, ray.travel * 0.5, waterY)
	assert(ray.body:GetPivot().Position.Y > waterY + 3, "breach visibly clears the surface")
	assert(pack:distance(ray.pos) >= 4.8, "no airborne capture")
	assert(not pack:noise(target + v(3, 0, 0), false), "footsteps cannot redirect an active dash")
	advance(pack, ray.travel * 0.5 - 0.01, waterY)
	assert(pack:distance(target) >= 4.8, "no capture before impact")
	advance(pack, 0.02, waterY)
	assert(pack:distance(target) < 0.1, "dash lands on the exact splash")
	assert(ray.body:GetPivot().Position.Y > waterY, "visible at impact")
	-- Another player's footsteps during the same impact must not disarm it.
	local nearby = target + v(2, 0, 0)
	assert(not pack:noise(nearby, false), "footsteps cannot cancel a landing")
	advance(pack, 0.69, waterY)
	assert(pack:distance(target) < 0.1, "impact still dangerous at +0.70s")
	assert(not pack:noise(nearby, false), "protect the whole impact window")
	advance(pack, 0.04, waterY)
	assert(pack:distance(target) >= 4.8, "impact no longer dangerous at +0.74s")
	advance(pack, 0.87, waterY)
	assert(ray.body:GetPivot().Position.Y < waterY, "dive after landing")
	assert(pack:distance(target) >= 4.8, "no residual damage after dive")
end

local function surge()
	assert(Channels.tide(8) == "Rising" and Channels.tide(17) == "Falling", "tide transitions")
	assert(Channels.tide(21) == "Low" and Channels.tide(12) == "High", "tide cycle")
	assert(#Channels.bounds == 6 and #map.checkpoints == 5, "six basins and five relays")
	assert(map.water.Size.X >= 128 and map.exit.Position.Z < -700, "expanded basin and archive")
	for index, pier in map.checkpoints do
		assert(Channels.at(pier.Z) == nil, "dry relay")
		assert(
			Channels.aim(pier.Z, 1) == index and Channels.aim(pier.Z, -1) == index + 1,
			"throw from either side of relay"
		)
	end
	local root = Instance.new("Folder")
	local pack = Hunter.new(root, 1, 14)
	assert(
		#pack.rays == 6 and not pack:noise(map.checkpoints[5], false),
		"population and dry relay"
	)
	-- A splash on a submerged hunter must still receive the full warning.
	strike(pack, 1, pack.rays[1].pos, Channels.low)
	local stone = v(23, 0, -52)
	local impact = v(-23, 0, -46)
	assert(pack:noise(impact, false), "launch against a second splash")
	advance(pack, pack.rays[1].travel + 0.1, Channels.low)
	assert(pack:distance(impact) < 0.1, "hunter landed before stone")
	assert(pack:noise(stone, true) and not pack:noise(stone, false), "lure priority")
	assert(pack:distance(impact) >= 4.8, "stone can divert a landed hunter")
	advance(pack, 1.4, Channels.low)
	assert(pack:distance(stone) >= 4.8, "a lure never captures its thrower")
	pack:destroy()
	local fast = Hunter.new(root, 1, 21)
	strike(fast, 5, v(48, 0, -451), Channels.high)
	strike(fast, 6, v(-48, 0, -645), Channels.low)
	fast:destroy()
	assert(#root:GetChildren() == 0, "remove rays and effects")
	root:Destroy()
	print("[Playtest] PASS six channels, near and distant breaches, impact timing, dive and lure")
end

local function checkRelays(saved: number, playing: boolean)
	assert(#map.relays == #map.checkpoints, "one signal per relay")
	for i, relay in map.relays do
		local text = relay.status.Text
		local done = string.find(text, "저장 완료", 1, true) ~= nil
		local nextUp = string.find(text, "다음 중계소", 1, true) ~= nil
		assert(done == (i <= saved), "saved signal " .. i)
		assert(nextUp == (playing and i == saved + 1), "next signal " .. i)
	end
end

local function checkArchive()
	local all = true
	for i, camera in map.cameras do
		local captured = session.digits[i] ~= "-"
		assert(camera:GetAttribute("Captured") == captured, "camera signal " .. i)
		all = all and captured
	end
	assert(map.exit:GetAttribute("Ready") == all, "exit signal requires all four clues")
end

local function run()
	surge()
	local suite = require(script.Parent:WaitForChild("Round.spec"))
	suite()
	untilTrue("first player", 30, function()
		return #session.order >= 1
	end)
	local p = assert(Players:GetPlayerByUserId(session.order[1]))
	local c = p.Character or p.CharacterAdded:Wait()
	local root = c:WaitForChild("HumanoidRootPart") :: BasePart
	local function move(at: Vector3)
		root.AssemblyLinearVelocity = Vector3.zero
		root.CFrame = CFrame.new(at)
		task.wait(0.5)
	end
	task.wait(2)
	assert(#session.order == 1, "Run this check in single-player Play mode")
	Match.request(p, "Start", nil)
	untilTrue("start", 6, function()
		return session.phase == "Playing"
	end)
	assert(map.model:FindFirstChild("EchoHunters"))
	checkRelays(0, true)
	checkArchive()
	local member = session.members[p.UserId]
	Match.request(p, "Throw", v(1, 0, -1))
	assert(member.nextThrow > os.clock(), "decoy launched")
	task.wait(0.65)
	assert(not map.model:FindFirstChild("Decoy"), "decoy resolved")
	move(v(-23, 3, -46))
	task.wait(1)
	assert(member.downUntil == 0, "decoy distracts the hunter")
	move(map.start)
	task.wait(2.6)
	assert(member.downUntil == 0 and not root.Anchored, "safe back on dry land after lure")
	print("[Playtest] PASS countdown, decoy and lure immunity")
	-- Let the first high tide arrive before the live splash and audio check.
	task.wait(7)
	move(v(-17, 3, -52))
	assert(member.downUntil == 0, "player has time to evade the first breach")
	untilTrue("captured after splash", 12, function()
		return member.downUntil > 0
	end)
	assert(root.Anchored and root:FindFirstChild("Rescue"), "rescue prompt")
	Match.request(p, "Recover", nil)
	task.wait(0.5)
	assert(
		not root.Anchored
			and session.recoveries == 4
			and math.abs(root.Position.Z - map.start.Z) < 3,
		"buoy"
	)
	move(map.checkpoints[1])
	untilTrue("checkpoint", 2, function()
		return session.checkpoint == 1
	end)
	checkRelays(1, true)
	print("[Playtest] PASS water, hunter, capture, recovery, checkpoint")
	local tile = map.fragile[1]
	move(tile.Position + v(0, 4, 0))
	move(map.checkpoints[1])
	untilTrue("tile sinks", 3, function()
		return not tile.CanCollide
	end)
	untilTrue("tile returns", 4, function()
		return tile.CanCollide
	end)
	print("[Playtest] PASS sinking tile and return")
	move(map.cameras[1].Position + v(0, 0, 4))
	Match.interact(p, 1)
	assert(table.concat(session.digits) == "----", "no archive shortcut before all relays")
	checkArchive()
	move(map.checkpoints[3])
	assert(session.checkpoint == 1, "cannot skip intermediate checkpoint")
	checkRelays(1, true)
	move(map.checkpoints[2])
	assert(session.checkpoint == 2, "second checkpoint")
	move(map.checkpoints[1])
	assert(session.checkpoint == 2, "no checkpoint regression")
	checkRelays(2, true)
	move(map.checkpoints[3])
	assert(session.checkpoint == 3, "third checkpoint")
	move(map.checkpoints[5])
	assert(session.checkpoint == 3, "cannot skip new relay")
	move(map.checkpoints[4])
	assert(session.checkpoint == 4, "fourth checkpoint")
	move(map.checkpoints[5])
	assert(session.checkpoint == 5, "fifth checkpoint")
	checkRelays(5, true)
	Match.interact(p, 1)
	assert(table.concat(session.digits) == "----", "reject remote shot after all relays")
	move(v(-56, 4, -636))
	assert(root.Position.X < -50, "outer channel is playable")
	untilTrue("outer edge hunter", 4, function()
		return member.downUntil > 0
	end)
	Match.request(p, "Recover", nil)
	task.wait(0.5)
	assert(
		math.abs(root.Position.Z - map.checkpoints[5].Z) < 3 and session.recoveries == 3,
		"return to latest pier"
	)
	print("[Playtest] PASS sequential relays and last-pier recovery")
	-- Use the post-recovery shield while moving the tide clock over the same tile.
	local h = assert(c:FindFirstChildOfClass("Humanoid"))
	local started = session.started
	session.started = os.clock()
	move(v(6, 4, -189))
	assert(h.WalkSpeed == 16 and map.surface.Position.Y < -3, "low tile is dry")
	session.started = os.clock() - 13
	untilTrue("flood slows player", 0.9, function()
		return h.WalkSpeed == 8 and map.surface.Position.Y > -1.2
	end)
	session.started = os.clock() - 21
	untilTrue("drain restores speed", 0.9, function()
		return h.WalkSpeed == 16 and map.surface.Position.Y < -3
	end)
	session.started = started
	print("[Playtest] PASS low tile floods and drains")
	-- Stay still in open water. The initial noise is ignored during a lure,
	-- so detection must retry without requiring another step from the player.
	move(map.start)
	untilTrue("unprotected on dry land", 4, function()
		return os.clock() >= member.shield and os.clock() >= member.nextThrow
	end)
	Match.request(p, "Throw", v(1, 0, -1))
	assert(member.nextThrow > os.clock(), "second decoy launched")
	untilTrue("second decoy lands", 2, function()
		return not map.model:FindFirstChild("Decoy")
	end)
	move(v(-23, 3, -46))
	task.wait(1)
	assert(h.WalkSpeed == 8 and member.downUntil == 0, "stationary and protected by lure")
	untilTrue("stationary capture after lure expires", 8, function()
		return member.downUntil > 0
	end)
	Match.request(p, "Recover", nil)
	assert(member.shield > os.clock() and session.recoveries == 2, "fresh shield")
	task.wait(0.3)
	-- A separate basin avoids reusing the previous hunter's landing window.
	move(v(-56, 4, -636))
	task.wait(1.1)
	assert(h.WalkSpeed == 8 and member.downUntil == 0, "stationary under recovery shield")
	untilTrue("stationary capture after shield expires", 7, function()
		return member.downUntil > 0
	end)
	assert(os.clock() >= member.shield, "no early shield capture")
	Match.request(p, "Recover", nil)
	assert(not root.Anchored and session.recoveries == 1, "stationary checks recovered")
	task.wait(0.3)
	print("[Playtest] PASS stationary captures after lure and shield, safe on dry land")
	session.secret = "0482"
	for _, i in { 3, 1, 4, 2 } do
		move(map.cameras[i].Position + v(0, 0, 4))
		Match.interact(p, i)
		assert(session.digits[i] == session.secret:sub(i, i), "record camera " .. tostring(i))
		checkArchive()
	end
	assert(table.concat(session.digits) == "0482", "ordered digits")
	Match.request(p, "Code", "0482")
	assert(session.phase == "Playing", "require nearby console")
	move(map.exit.Position + v(0, 0, 4))
	Match.interact(p, 0)
	task.wait(0.45)
	Match.request(p, "Code", "4082")
	assert(session.phase == "Playing", "reject bad code")
	task.wait(1)
	Match.interact(p, 0)
	task.wait(1)
	Match.request(p, "Code", "0482")
	task.wait(1.8)
	assert(session.phase == "Won" and map.gate.Position.Y > 15, "open exit")
	checkArchive()
	print("[Playtest] PASS photographs, code, gate")
	Match.request(p, "Restart", nil)
	task.wait(0.5)
	assert(
		session.phase == "Lobby"
			and session.secret == ""
			and map.gate.Position.Y < 7
			and session.checkpoint == 0
			and not map.model:FindFirstChild("EchoHunters"),
		"reset state"
	)
	checkRelays(0, false)
	checkArchive()
	print("[Playtest] PASS restart, relay signs, camera and exit signals reset")

	Match.request(p, "Vote", "Hard")
	task.wait(0.25)
	Match.request(p, "Start")
	untilTrue("hard mode", 6, function()
		return session.phase == "Playing" and session.mode == "Hard"
	end)
	checkRelays(0, true)
	checkArchive()
	task.wait(0.8)
	p:SetAttribute("RunRoute", true)
	local archiveZ = -Channels.archive
	untilTrue("dry crossing", 110, function()
		return session.checkpoint == 5
			and root.Position.Z < archiveZ
			and root.Position.Y > 1
			and session.recoveries == 1
	end)
	task.wait(0.75)
	assert(
		session.phase == "Playing"
			and root.Position.Z < archiveZ
			and session.members[p.UserId].downUntil == 0,
		"land in the archive"
	)
	print("[Playtest] PASS hard route and shared checkpoint")
end

if game:GetService("RunService"):IsStudio() then
	local ok, message = pcall(run)
	if not ok then
		error("[Playtest] FAIL " .. tostring(message))
	end
end
