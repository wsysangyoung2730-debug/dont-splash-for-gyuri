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
move(host, v(-19, 3, -54))
waitFor("rescue cards", function()
	return got(host, "down") and got(guest, "alert")
end)
Match.rescue(host, guest)
assert(session.members[host.UserId].downUntil > 0, "no rescue from far away")
move(guest, v(-10, 4, -50.5))
Match.rescue(host, guest)
assert(
	session.members[host.UserId].downUntil == 0 and session.recoveries == 5,
	"free rescue nearby"
)
print("[Coop] PASS distance and free rescue")
for index, pier in map.checkpoints do
	move(host, pier)
	waitFor("shared checkpoint", function()
		return session.checkpoint == index
	end)
end
both("checkpoint")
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
assert(got(guest, "keypad") and session.phase == "Won", "guest solved keypad")
Match.request(host, "Restart", nil)
both("reset")
print("[Coop] PASS two clients, rescue, shared photos, guest code, results and reset")
