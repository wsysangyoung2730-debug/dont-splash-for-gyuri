--!strict
-- Isolated two-client Studio check. Verify rendered widgets as well as wire state.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
if not game:GetService("RunService"):IsStudio() then
	return
end
local link = RS:WaitForChild("TidalLink") :: RemoteEvent
local monitor = RS:WaitForChild("TestReceipts") :: RemoteEvent
local waves = RS:WaitForChild("WaveCues") :: RemoteEvent
local Project = require(RS:WaitForChild("Shared"):WaitForChild("Project"))
local player = Players.LocalPlayer
local ui = player:WaitForChild("PlayerGui"):WaitForChild("ObservatoryHUD"):WaitForChild("SafeArea")
local sent: { [string]: boolean } = {}
local function receipt(key: string)
	if sent[key] then
		return
	end
	sent[key] = true
	print("[Crew] " .. key)
	monitor:FireServer(key)
end

-- Both displays must use the contact radius. The pre-impact warning must
-- turn active on landing, then disappear once the server window closes.
local effects = workspace:WaitForChild("LocalWaveEffects")
effects.ChildAdded:Connect(function(part)
	if part.Name ~= "ImpactZone" or not part:IsA("BasePart") or sent.zone then
		return
	end
	assert(not part.CanCollide and not part.CanQuery and not part.CanTouch, "visual only")
	assert(math.abs(part.Size.X - Project.captureRadius * 2) < 0.01, "display capture radius")
	assert(math.abs(part.Size.Z - part.Size.X) < 0.01, "circular hit area")
	assert(part:GetAttribute("Active") == false, "initial warning is harmless")
	local active = false
	part:GetAttributeChangedSignal("Active"):Connect(function()
		active = part:GetAttribute("Active") == true
	end)
	part.Destroying:Connect(function()
		if active then
			receipt("zone")
		end
	end)
end)

-- One ray attacks the stationary host in easy mode. Both players should
-- receive the same events in order, even if a listener attenuates the sound.
local sequence = { "Splash", "Breach", "Land" }
local nextCue = 1
local lastStamp = 0
local splash = Vector3.zero
waves.OnClientEvent:Connect(function(kind: string, point: Vector3, duration: number, stamp: number)
	if sent.attack then
		return
	end
	assert(
		kind == sequence[nextCue],
		"first strike expected " .. tostring(sequence[nextCue]) .. ", got " .. kind
	)
	assert(stamp >= lastStamp, "cue timestamps went backwards")
	if kind == "Splash" then
		splash = point
	elseif kind == "Breach" then
		assert(duration > 0 and duration <= 1.3, "missing dash duration")
		assert((point - splash).Magnitude > 8, "breach must precede the impact point")
	else
		assert((point - splash).Magnitude < 1, "impact must return to the splash")
		receipt("attack")
	end
	lastStamp = stamp
	nextCue += 1
end)

local function visible(name: string): boolean
	local part = ui:FindFirstChild(name)
	return if part and part:IsA("Frame") then part.Visible else false
end
link.OnClientEvent:Connect(function(kind: string, s: any)
	if kind == "RetryCode" and sent.keypad and not sent.retry then
		task.wait(0.24)
		local pad = ui:FindFirstChild("Exit") :: Frame
		local feedback = pad:FindFirstChild("Feedback") :: TextLabel
		local timer = pad:FindFirstChild("Remaining") :: TextLabel
		assert(pad.Visible and feedback.Text:find("암호가 달라요"), "retry in same keypad")
		assert(timer.Text:match("^%d%d:%d%d$"), "timer still visible in keypad")
		receipt("retry")
		link:FireServer("Code", "0716")
		return
	end
	if kind ~= "State" or #s.roster ~= 2 then
		return
	end
	task.wait(0.05)
	if s.phase == "Lobby" and visible("Lobby") then
		if sent.win then
			assert(not visible("Exit") and not visible("Alert"), "no stale prompt")
			assert(s.waterEntries == 0 and s.rescues == 0 and not s.newBest, "new round counters")
			receipt("reset")
			return
		end
		if not s.ready and not s.host and not sent.ready then
			receipt("ready")
			link:FireServer("Ready")
		elseif s.host and s.canStart and not sent.start then
			receipt("start")
			link:FireServer("Start")
		end
	elseif s.phase == "Playing" then
		if s.checkpoint == 5 and visible("Mission") and visible("Tide") then
			local mission = ui:FindFirstChild("Mission") :: Frame
			for _, label in mission:GetChildren() do
				if
					label:IsA("TextLabel")
					and label.Visible
					and label.Text:match("중계소%s*5%s*/%s*5")
				then
					receipt("checkpoint")
				end
			end
			if s.recoveries == 4 and s.stage == 6 and not s.down and not s.roster[2].down then
				receipt("return")
			end
		end
		if visible("Mission") then
			receipt("mission")
		end
		if s.down and visible("Rescue") then
			receipt("down")
		end
		if (s.roster[1].down or s.roster[2].down) and not s.down and visible("Alert") then
			local alert = ui:FindFirstChild("Alert") :: Frame
			local bearing = alert:FindFirstChild("Bearing") :: Frame
			local countdown = alert:FindFirstChild("RescueTime") :: TextLabel
			if bearing.Visible and countdown.Visible and countdown.Text:match("%d+초") then
				receipt("alert")
			end
		end
		if s.protection > 0 and visible("Watch") then
			local watch = ui:FindFirstChild("Watch") :: Frame
			local shield = watch:FindFirstChild("Protection") :: Frame
			if shield.Visible and shield.Size.X.Offset > 0 then
				receipt("shield")
			end
		end
		if s.digits == "0716" and visible("Photos") then
			local strip = ui:FindFirstChild("Photos") :: Frame
			local code = ""
			for i = 1, 4 do
				local box = strip:FindFirstChild("Photo" .. i) :: Frame
				local text = box:FindFirstChildOfClass("TextLabel") :: TextLabel
				code ..= text.Text
			end
			if code == "0716" then
				receipt("shared")
			end
		end
		if not s.host and visible("Exit") and not sent.keypad then
			receipt("keypad")
			link:FireServer("Code", "0715")
		end
	elseif s.phase == "Won" and visible("Results") then
		local summary = ui:FindFirstChild("Results") :: Frame
		for index, expected in { tostring(s.waterEntries), "1", "4 / 4" } do
			local box = summary:FindFirstChild("Total" .. index) :: Frame
			local number = box:FindFirstChild("Value") :: TextLabel
			assert(number.Text == expected, "correct team total " .. index)
		end
		assert(not visible("Exit") and s.waterEntries >= 2 and s.newBest, "results after retry")
		receipt("win")
	end
end)
