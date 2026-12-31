--!strict
-- This script belongs exclusively in the test place. Never install it in a live game.
local Players = game:GetService("Players")
local Server = game:GetService("ServerScriptService"):WaitForChild("Server")
local Match = require(Server:WaitForChild("Match"))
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

local function run()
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
	move(map.checkpoint)
	untilTrue("checkpoint", 2, function()
		return session.checkpoint
	end)
	print("[Playtest] PASS water, hunter, capture, recovery, checkpoint")
	local tile = map.fragile[1]
	move(tile.Position + v(0, 4, 0))
	move(map.checkpoint)
	untilTrue("tile sinks", 3, function()
		return not tile.CanCollide
	end)
	untilTrue("tile returns", 4, function()
		return tile.CanCollide
	end)
	print("[Playtest] PASS sinking tile and return")
	Match.interact(p, 1)
	assert(table.concat(session.digits) == "----", "reject remote shot")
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
			and not session.checkpoint,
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
	untilTrue("dry crossing", 24, function()
		return session.checkpoint
			and root.Position.Z < -156
			and root.Position.Y > 1
			and session.recoveries == 1
	end)
	task.wait(0.75)
	assert(session.phase == "Playing" and root.Position.Z < -154, "land in the archive")
	print("[Playtest] PASS hard route and shared checkpoint")
end

if game:GetService("RunService"):IsStudio() then
	local ok, message = pcall(run)
	if not ok then
		error("[Playtest] FAIL " .. tostring(message))
	end
end
