--!strict
local Players = game:GetService("Players")
local Server = game:GetService("ServerScriptService"):WaitForChild("Server")
local Match = require(Server:WaitForChild("Match"))
local Course = require(Server:WaitForChild("Course"))
local map = Course.map
local session = Match.round
local v = Vector3.new

local function waitFor(name: string, test: () -> boolean)
	local deadline = os.clock() + (if name == "two clients" then 120 else 35)
	repeat
		task.wait(0.1)
		if test() then
			return
		end
	until os.clock() > deadline
	error("[Coop] FAIL " .. name)
end

if not game:GetService("RunService"):IsStudio() then
	return
end
local receipts: { [number]: { [string]: boolean } } = {}
local monitor = Instance.new("RemoteEvent")
monitor.Name = "TestReceipts"
monitor.OnServerEvent:Connect(function(p: Player, tag: string)
	if type(tag) ~= "string" or #tag > 12 then
		return
	end
	receipts[p.UserId] = receipts[p.UserId] or {}
	receipts[p.UserId][tag] = true
	print("[Coop] " .. p.Name .. " " .. tag)
end)
monitor.Parent = game:GetService("ReplicatedStorage")
waitFor("two clients", function()
	return #session.order == 2
end)
local host = assert(Players:GetPlayerByUserId(session.order[1]), "host arrived")
local guest = assert(Players:GetPlayerByUserId(session.order[2]), "guest arrived")
local function got(p: Player, tag: string): boolean
	local r = receipts[p.UserId]
	return r ~= nil and r[tag] == true
end
local function both(tag: string)
	waitFor(tag, function()
		return got(host, tag) and got(guest, tag)
	end)
end
local function move(player: Player, at: Vector3)
	local c = assert(player.Character, "has avatar")
	local root = c:WaitForChild("HumanoidRootPart") :: BasePart
	root.AssemblyLinearVelocity = v(0, 0, 0)
	root.CFrame = CFrame.new(at)
	task.wait(0.55)
end

both("mission")
assert(#map.checkpoints == 5, "expected five shared relays")
move(host, v(-19, 3, -54))
waitFor("rescue cards", function()
	return got(host, "down") and got(guest, "alert")
end)
both("attack")
both("zone")
print("[Coop] PASS Splash, Breach, Land and warning radius on both clients")
Match.rescue(host, guest)
assert(session.members[host.UserId].downUntil > 0, "no rescue from far away")
move(guest, v(-10, 4, -50.5))
Match.rescue(host, guest)
assert(
	session.members[host.UserId].downUntil == 0 and session.recoveries == 5,
	"free rescue nearby"
)
waitFor("rescued host protected", function()
	return got(host, "shield")
end)
assert(session.rescues == 1, "one team rescue")
print("[Coop] PASS rescue bearing, countdown, distance, protection and free rescue")
for index, pier in map.checkpoints do
	move(host, pier)
	waitFor("shared checkpoint", function()
		return session.checkpoint == index
	end)
end
both("checkpoint")
-- The guest stayed behind in basin 1. A catch on the far side of basin 5
-- must now return them to the fifth relay unlocked by the host.
move(guest, v(56, 4, -382))
waitFor("guest capture and host warning", function()
	return got(guest, "down") and got(host, "alert")
end)
Match.request(guest, "Recover", nil)
waitFor("guest at shared relay", function()
	local root = guest.Character and guest.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil
		and root:IsA("BasePart")
		and not root.Anchored
		and math.abs(root.Position.Z - map.checkpoints[5].Z) < 3
		and session.members[guest.UserId].downUntil == 0
end)
assert(session.recoveries == 4 and session.checkpoint == 5, "one shared buoy and no rollback")
both("return")
both("shield")
assert(session.rescues == 1, "self recovery is not a teammate rescue")
print("[Coop] PASS five relay displays, guest recovery and shared buoy")
session.secret = "0716"
for i, target in map.cameras do
	local player = if i % 2 == 1 then host else guest
	move(player, target.Position + v(0, 0, 4))
	Match.interact(player, i)
end
both("shared")
move(guest, map.exit.Position + v(0, 0, 4))
Match.interact(guest, 0)
both("win")
assert(
	got(guest, "keypad") and got(guest, "retry") and session.phase == "Won",
	"guest solved keypad"
)
print("[Coop] PASS retry on same keypad, countdown and team totals")
Match.request(host, "Restart", nil)
both("reset")
print("[Coop] PASS two clients, rescue, shared photos, guest code, results and reset")
