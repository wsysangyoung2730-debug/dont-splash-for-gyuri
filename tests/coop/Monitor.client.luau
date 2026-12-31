--!strict
-- Isolated two-client Studio check. Verify rendered widgets as well as wire state.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
if not game:GetService("RunService"):IsStudio() then
	return
end
local link = RS:WaitForChild("TidalLink") :: RemoteEvent
local monitor = RS:WaitForChild("TestReceipts") :: RemoteEvent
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
		if s.checkpoint == 3 then
			receipt("checkpoint")
		end
		if visible("Mission") then
			receipt("mission")
		end
		if s.down and visible("Rescue") then
			receipt("down")
		end
		if s.roster[1].down and not s.down and visible("Alert") then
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
