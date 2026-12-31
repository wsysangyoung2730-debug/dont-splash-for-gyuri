--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local PhysicsService = game:GetService("PhysicsService")
local Project = require(ReplicatedStorage.Shared.Project)
local Channels = require(script.Parent.Channels)
local Course = require(script.Parent.Course)
local Round = require(script.Parent.Round)
local map = Course.map
local round = Round.new()
local Match = {}

-- Only one party uses the physical course at a time. Late arrivals wait on the pier.
local channel = Instance.new("RemoteEvent")
channel.Name = "TidalLink"
local queue: { Player } = {}
type Signals = {
	wet: boolean,
	near: boolean,
	stage: number,
	nextSplash: number,
	rushUntil: number,
	nextInput: number,
	terminal: boolean,
	lastRoot: BasePart?,
	marker: Highlight?,
	rescue: ProximityPrompt?,
	nextPhoto: number,
}
local status: { [Player]: Signals } = {}
local cameras: { ProximityPrompt } = {}
local terminal = Course.prompt(map.exit, "출구 제어반", "암호 입력", 10, 0.2)
local dirty = true
local function toast(player: Player, message: string)
	channel:FireClient(player, "Notice", message)
end

local function tellTeam(message: string, except: Player?)
	for _, p in queue do
		if p ~= except and round.members[p.UserId] then
			toast(p, message)
		end
	end
end

local function getBody(p: Player): (BasePart?, Humanoid?)
	local character = p.Character
	local h = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if h and h.Health > 0 and root and root:IsA("BasePart") then
		return root, h
	end
	return nil, nil
end

local function clearDown(p: Player)
	local info = status[p]
	if info.marker then
		info.marker:Destroy()
		info.marker = nil
	end
	if info.rescue then
		info.rescue:Destroy()
		info.rescue = nil
	end
	local root, h = getBody(p)
	if root and h then
		root.Anchored = false
		h.WalkSpeed = 16
		h.UseJumpPower = true
		h.JumpPower = 50
		h.AutoRotate = true
	end
	info.wet, info.near, info.terminal = false, false, false
	info.nextSplash = 0
	info.rushUntil = 0
end

local function place(p: Player, at: Vector3)
	clearDown(p)
	local root = getBody(p)
	if not root then
		return
	end
	local slot = table.find(round.order, p.UserId) or 1
	local offset = ({ 0, -4, 4, 8 })[slot]
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	root.CFrame = CFrame.new(at + Vector3.new(offset, 0, 0))
	status[p].lastRoot = root
	channel:FireClient(p, "Face", at)
end

local function returnPlayer(p: Player)
	local at = map.checkpoints[round.checkpoint] or map.start
	place(p, at)
	status[p].stage = round.checkpoint + 1
	toast(p, "구조 부표 사용  ·  3초 동안 보호됩니다.")
end

local function admit()
	for _, p in queue do
		round:join(p.UserId)
	end
	dirty = true
end

local function switchPhase()
	local phase = round.phase
	dirty = true
	terminal.Enabled = phase == "Playing"
	terminal.ActionText = "단서 확인"
	for i, prompt in cameras do
		prompt.Enabled = phase == "Playing"
		prompt.ActionText = "숫자 촬영"
		prompt.ObjectText = string.format("관측기 %02d", i)
	end
	if phase == "Lobby" then
		Course.stop(false)
		admit()
		for _, p in queue do
			place(p, map.lobby)
			status[p].stage = 1
			status[p].nextPhoto = 0
		end
	elseif phase == "Playing" then
		local mode = round:settings()
		Course.begin(mode.count, mode.speed)
		for _, p in queue do
			if round.members[p.UserId] then
				place(p, map.start)
			end
		end
	elseif phase == "Won" or phase == "Lost" then
		Course.stop(phase == "Won")
		for _, p in queue do
			clearDown(p)
		end
	end
end

local function sendState(now: number)
	local roster = {}
	for _, p in queue do
		local uid = p.UserId
		local member = round.members[uid]
		if member then
			local downRoot = if member.downUntil > now then getBody(p) else nil
			table.insert(roster, {
				name = p.DisplayName,
				ready = member.ready,
				host = round.order[1] == uid,
				down = member.downUntil > 0,
				rescueAt = if downRoot then downRoot.Position else nil,
				remaining = if downRoot then member.downUntil - now else nil,
			})
		end
	end
	local tide, tideTime = Channels.tide(round.elapsed)
	local digits = table.concat(round.digits)
	local canStart = round:canStart()
	for _, p in queue do
		local info = status[p]
		local member = round.members[p.UserId]
		local active = member ~= nil
		channel:FireClient(p, "State", {
			phase = round.phase,
			mode = round.mode,
			host = round.order[1] == p.UserId,
			playing = active,
			ready = if member then member.ready else false,
			canStart = canStart,
			roster = roster,
			time = math.max(0, round.deadline - now),
			elapsed = round.elapsed,
			recoveries = round.recoveries,
			protection = if member then math.max(0, member.shield - now) else 0,
			waterEntries = round.waterEntries,
			rescues = round.rescues,
			newBest = round.newBest,
			down = if member then member.downUntil > 0 else false,
			bleed = if member then math.max(0, member.downUntil - now) else 0,
			wet = info.wet,
			near = info.near,
			cooldown = if member then math.max(0, member.nextThrow - now) else 0,
			digits = if active then digits else "----",
			stage = info.stage,
			checkpoint = round.checkpoint,
			tide = tide,
			tideTime = tideTime,
			rush = info.wet and now < info.rushUntil,
			hint = round.reason,
			best = round.best[round.mode] or 0,
		})
	end
	dirty = false
end

local function rescue(p: Player, other: Player)
	if p == other or not status[p] or not status[other] then
		return
	end
	local a, b = getBody(p), getBody(other)
	if not a or not b or (a.Position - b.Position).Magnitude > 13 then
		return
	end
	local member = round.members[p.UserId]
	if
		not member
		or member.downUntil <= os.clock()
		or not round:rescue(p.UserId, other.UserId, os.clock())
	then
		return
	end
	clearDown(p)
	-- Lift the rescued teammate to the rescuer, even when the latter is on a high ledge.
	a.CFrame = CFrame.new(b.Position + Vector3.new(0, 2, 0))
	a.AssemblyLinearVelocity = Vector3.zero
	tellTeam(other.DisplayName .. " 님이 " .. p.DisplayName .. " 님을 구조했어요!")
	dirty = true
end

local function immobilize(p: Player, root: BasePart)
	local info = status[p]
	root.Anchored = true
	info.wet, info.near, info.terminal = false, false, false
	local marker = Instance.new("Highlight")
	marker.FillColor = Color3.fromRGB(247, 83, 68)
	marker.OutlineColor = Color3.fromRGB(255, 222, 120)
	marker.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	marker.Adornee = p.Character
	marker.Parent = root
	info.marker = marker
	local prompt = Course.prompt(root, p.DisplayName, "동료 구조", 12, 0.8)
	prompt.Name = "Rescue"
	prompt:SetAttribute("Owner", p.UserId)
	prompt.Triggered:Connect(function(other)
		rescue(p, other)
	end)
	info.rescue = prompt
	dirty = true
end

local function checkBody(p: Player, now: number)
	local uid = p.UserId
	local member = round.members[uid]
	local info = status[p]
	local root, h = getBody(p)
	if not root or not h then
		return
	end
	if not member or round.phase ~= "Playing" then
		if
			(not member or round.phase == "Lobby" or round.phase == "Countdown")
			and (root.Position.Z < -15 or root.Position.Y < -7)
		then
			place(p, map.lobby)
		end
		return
	end
	if info.lastRoot ~= root then
		-- The first character can finish loading after the countdown.
		local firstSpawn = info.lastRoot == nil
		place(p, map.checkpoints[round.checkpoint] or map.start)
		if firstSpawn then
			return
		end
		-- A character reset cannot bypass the price of a recovery.
		if member.downUntil == 0 then
			member.shield = 0
			round:capture(uid, now)
		end
		immobilize(p, root)
	end
	if member.downUntil > 0 then
		return
	end
	local pos = root.Position
	if
		pos.Y < -9
		or math.abs(pos.X) > Channels.halfWidth + 2
		or pos.Z > -14
		or pos.Z < -Channels.archive - 64
	then
		place(p, map.checkpoints[round.checkpoint] or map.start)
		return
	end
	info.stage = Channels.stage(pos.Z)
	-- Unlock only the next pier and only on a landing. Backtracking never
	-- overwrites a later recovery point reached by a teammate.
	local nextIndex = round.checkpoint + 1
	local pier = map.checkpoints[nextIndex]
	if
		pier
		and math.abs(pos.Z - pier.Z) <= 8
		and pos.Y >= 1
		and h.FloorMaterial ~= Enum.Material.Air
	then
		round.checkpoint = nextIndex
		Course.saveRelay(nextIndex)
		tellTeam(
			string.format(
				"중계소 %d / %d  ·  파티 복귀 지점 저장",
				nextIndex,
				#map.checkpoints
			)
		)
		dirty = true
	end
	if info.terminal and (pos - map.exit.Position).Magnitude > 11 then
		info.terminal = false
		channel:FireClient(p, "Close")
	end
	local wet, distance = Course.sense(root, h, now, round:settings().delay)
	info.near = distance < 15 and info.stage <= #Channels.bounds
	-- Water keeps agitating while a player stands in it. A decoy or recovery
	-- shield buys time to leave, but cannot hide someone for the entire round.
	if wet and (not info.wet or now >= info.nextSplash) then
		if not info.wet then
			round.waterEntries += 1
		end
		if Course.splash(pos) then
			info.rushUntil = now + 1.25
			dirty = true
		end
		info.nextSplash = now + 1.25
	end
	if wet ~= info.wet then
		h.WalkSpeed = if wet then 8 else 16
		info.wet = wet
		dirty = true
	end
	if wet and distance < Project.captureRadius and round:capture(uid, now) then
		immobilize(p, root)
	end
end

local function interact(p: Player, index: number)
	local now, uid = os.clock(), p.UserId
	local info = status[p]
	local root = getBody(p)
	if
		not info
		or not root
		or not round:active(uid, now)
		or round.checkpoint < #map.checkpoints
	then
		return
	end
	local target = if index == 0 then map.exit else map.cameras[index]
	if not target or (root.Position - target.Position).Magnitude > 11 or now < info.nextPhoto then
		return
	end
	info.nextPhoto = now + 0.3
	if index == 0 then
		if table.find(round.digits, "-") then
			toast(p, "관측기 네 곳을 먼저 촬영하세요.")
		else
			info.terminal = true
			sendState(now)
			channel:FireClient(p, "Keypad")
		end
	else
		local fresh = round.digits[index] == "-"
		local digit = round:shoot(uid, index, now)
		if not digit then
			return
		end
		Course.develop(index)
		if map.exit:GetAttribute("Ready") then
			terminal.ActionText = "암호 입력"
		end
		cameras[index].ActionText = "다시 촬영"
		channel:FireClient(p, "Photo", index, digit, target.Position)
		if fresh then
			tellTeam(
				string.format("%s 님이 %02d번 단서를 공유했어요.", p.DisplayName, index),
				p
			)
		end
		dirty = true
	end
end

local function request(p: Player, action: string, value: any)
	local info = status[p]
	local now, uid = os.clock(), p.UserId
	if not info or now < info.nextInput or type(action) ~= "string" then
		return
	end
	info.nextInput = now + 0.1
	if round.phase == "Lobby" then
		if round:lobby(uid, action, if type(value) == "string" then value else nil, now) then
			if round.phase == "Countdown" then
				switchPhase()
			end
			dirty = true
		end
		return
	end
	if
		action == "Restart"
		and round.order[1] == uid
		and (round.phase == "Lost" or round.phase == "Won")
	then
		round:reset()
		switchPhase()
		return
	end
	local root = getBody(p)
	if not root then
		return
	end
	if action == "Recover" and round:rescue(uid, uid, now) then
		returnPlayer(p)
		dirty = true
		return
	end
	if not round:active(uid, now) then
		return
	end
	if
		action == "Code"
		and info.terminal
		and (root.Position - map.exit.Position).Magnitude <= 11
	then
		if type(value) ~= "string" or #value ~= 4 or not string.match(value, "^%d%d%d%d$") then
			return
		end
		if round:unlock(uid, value, now) then
			switchPhase()
		else
			channel:FireClient(p, "RetryCode")
		end
	elseif
		action == "Throw"
		and typeof(value) == "Vector3"
		and Channels.stage(root.Position.Z) <= #Channels.bounds
	then
		local member = round.members[uid]
		if now < member.nextThrow then
			return
		end
		if Course.throw(root.Position + Vector3.new(0, 1, 0), value) then
			member.nextThrow = now + 6
			dirty = true
		else
			toast(p, "수로 쪽을 바라보고 던져 보세요.")
		end
	end
end

local function onCharacter(p: Player, character: Model)
	local function assign(node: Instance)
		if node:IsA("BasePart") then
			node.CollisionGroup = "SurveyCrew"
		end
	end
	character.DescendantAdded:Connect(assign)
	for _, child in character:GetDescendants() do
		assign(child)
	end
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root or p.Character ~= character or not status[p] then
		return
	end
	if round.phase ~= "Playing" or not round.members[p.UserId] then
		place(p, map.lobby)
	end
end

local function connected(p: Player)
	if status[p] then
		return
	end
	table.insert(queue, p)
	status[p] = {
		wet = false,
		near = false,
		stage = 1,
		nextSplash = 0,
		rushUntil = 0,
		nextInput = 0,
		terminal = false,
		lastRoot = nil,
		marker = nil,
		rescue = nil,
		nextPhoto = 0,
	}
	admit()
	p.CharacterAdded:Connect(function(c)
		onCharacter(p, c)
	end)
	if p.Character then
		task.spawn(onCharacter, p, p.Character)
	end
end

local function removed(p: Player)
	local i = table.find(queue, p)
	if not i then
		return
	end
	table.remove(queue, i)
	local before = round.phase
	round:leave(p.UserId)
	clearDown(p)
	status[p] = nil
	if before ~= round.phase then
		switchPhase()
	else
		admit()
	end
end

local accumulated, nextState = 0, 0
local function heartbeat(dt: number)
	accumulated += dt
	if accumulated < 1 / 20 then
		return
	end
	local now, before = os.clock(), round.phase
	local returned = round:tick(now)
	if before ~= round.phase then
		switchPhase()
	end
	if round.phase == "Playing" then
		Course.step(math.min(accumulated, 0.2), now, round.elapsed)
		for _, uid in returned do
			local p = Players:GetPlayerByUserId(uid)
			if p and status[p] then
				returnPlayer(p)
			end
		end
	end
	accumulated = 0
	for _, p in queue do
		checkBody(p, now)
	end
	if dirty or now >= nextState then
		sendState(now)
		nextState = now + (if round.phase == "Lobby" then 0.5 else 0.2)
	end
end

function Match.start()
	if not PhysicsService:IsCollisionGroupRegistered("SurveyCrew") then
		PhysicsService:RegisterCollisionGroup("SurveyCrew")
	end
	PhysicsService:CollisionGroupSetCollidable("SurveyCrew", "SurveyCrew", false)
	for index, target in map.cameras do
		local prompt = Course.prompt(target, "", "숫자 촬영", 10, 0.35)
		cameras[index] = prompt
		prompt.Triggered:Connect(function(p)
			interact(p, index)
		end)
	end
	terminal.Triggered:Connect(function(p)
		interact(p, 0)
	end)
	switchPhase()
	Players.PlayerAdded:Connect(connected)
	Players.PlayerRemoving:Connect(removed)
	for _, p in Players:GetPlayers() do
		connected(p)
	end
	channel.OnServerEvent:Connect(request)
	channel.Parent = ReplicatedStorage
	RunService.Heartbeat:Connect(heartbeat)
end

-- Server-only entry points also drive the separate Studio test place.
Match.round = round
Match.request = request
Match.interact = interact
Match.rescue = rescue
return Match
