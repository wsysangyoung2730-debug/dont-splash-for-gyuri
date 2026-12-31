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

local function surge()
	assert(Channels.tide(8) == "Rising" and Channels.tide(17) == "Falling", "tide transitions")
	assert(Channels.tide(21) == "Low" and Channels.tide(12) == "High", "tide cycle")
	assert(Channels.aim(-162, 1) == 2 and Channels.aim(-162, -1) == 3, "throw from pier")
	local root = Instance.new("Folder")
	local pack = Hunter.new(root, 1, 14)
	local point = v(23, 0, -52)
	assert(pack:noise(point, false) and #pack.rays == 4, "per-channel population")
	assert(pack.rays[1].mode == "hunt" and pack.rays[2].mode == "idle", "isolated hunt")
	for _ = 1, 26 do
		pack:step(0.05, Channels.low)
	end
	assert(pack:distance(point) < 0.1, "dash reaches splash within 1.3 seconds")
	assert(pack:noise(point, true) and not pack:noise(point, false), "lure priority")
	pack:destroy()
	root:Destroy()
	print("[Playtest] PASS tide clock, separate channels and dash speed")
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
	print("[Playtest] PASS countdown, decoy and lure immunity")
	move(v(-17, 3, -52))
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
	Match.interact(p, 1)
	assert(table.concat(session.digits) == "----", "reject remote shot")
	move(map.checkpoints[3])
	assert(session.checkpoint == 1, "cannot skip intermediate checkpoint")
	move(map.checkpoints[2])
	assert(session.checkpoint == 2, "second checkpoint")
	move(map.checkpoints[1])
	assert(session.checkpoint == 2, "no checkpoint regression")
	move(map.checkpoints[3])
	assert(session.checkpoint == 3, "third checkpoint")
	move(v(24, 4, -269))
	untilTrue("fourth channel hunter", 4, function()
		return member.downUntil > 0
	end)
	Match.request(p, "Recover", nil)
	task.wait(0.5)
	assert(math.abs(root.Position.Z - map.checkpoints[3].Z) < 3, "return to latest pier")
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
	session.secret = "0482"
	for _, i in { 3, 1, 4, 2 } do
		move(map.cameras[i].Position + v(0, 0, 4))
		Match.interact(p, i)
		assert(session.digits[i] == session.secret:sub(i, i), "record camera " .. tostring(i))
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
	print("[Playtest] PASS photographs, code, gate")
	Match.request(p, "Restart", nil)
	task.wait(0.5)
	assert(
		session.phase == "Lobby"
			and session.secret == ""
			and map.gate.Position.Y < 7
			and session.checkpoint == 0,
		"reset state"
	)
	print("[Playtest] PASS restart and cleanup")

	Match.request(p, "Vote", "Hard")
	task.wait(0.25)
	Match.request(p, "Start")
	untilTrue("hard mode", 6, function()
		return session.phase == "Playing" and session.mode == "Hard"
	end)
	task.wait(0.8)
	p:SetAttribute("RunRoute", true)
	untilTrue("dry crossing", 42, function()
		return session.checkpoint == 3
			and root.Position.Z < -300
			and root.Position.Y > 1
			and session.recoveries == 1
	end)
	task.wait(0.75)
	assert(session.phase == "Playing" and root.Position.Z < -298, "land in the archive")
	print("[Playtest] PASS hard route and shared checkpoint")
end

if game:GetService("RunService"):IsStudio() then
	local ok, message = pcall(run)
	if not ok then
		error("[Playtest] FAIL " .. tostring(message))
	end
end
