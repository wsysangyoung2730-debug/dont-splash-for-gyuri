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
	if kind ~= "State" or #s.roster ~= 2 then
		return
	end
	task.wait(0.05)
	if s.phase == "Lobby" and visible("Lobby") then
		if sent.win then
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
			receipt("alert")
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
			link:FireServer("Code", s.digits)
		end
	elseif s.phase == "Won" and visible("Results") then
		receipt("win")
	end
end)
