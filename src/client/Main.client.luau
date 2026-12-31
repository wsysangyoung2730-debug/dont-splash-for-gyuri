--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Input = game:GetService("UserInputService")
local Prompts = game:GetService("ProximityPromptService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local Project = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Project"))
local Effects = require(script.Parent:WaitForChild("WaveEffects"))
local Interface = require(script.Parent:WaitForChild("Interface"))
local remote = ReplicatedStorage:WaitForChild("TidalLink") :: RemoteEvent
local player = Players.LocalPlayer
local v = Vector3.new
local phase = ""
local active = false
local down = false
local showingLobby = false
local tint = Instance.new("ColorCorrectionEffect")
tint.Name = "SurveyVision"
tint.Parent = Lighting
local previousTint = ""

local function send(action: string, data: string?)
	if action == "Throw" then
		local camera = workspace.CurrentCamera
		if not camera or not active or down then
			return
		end
		remote:FireServer("Throw", camera.CFrame.LookVector)
	else
		remote:FireServer(action, data)
	end
end

local ui = Interface.new(send, Effects.settings)
local function view(at: Vector3)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	showingLobby = false
	camera.CameraType = Enum.CameraType.Custom
	camera.FieldOfView = 70
	camera.CFrame = CFrame.lookAt(at + v(0, 6, 11), at - v(0, 1, 4))
end

-- Frame the station to the left of the lobby controls. Restore the Roblox
-- camera before players need to make the first jump.
RunService:BindToRenderStep("StationLobby", Enum.RenderPriority.Camera.Value + 1, function()
	if not showingLobby then
		return
	end
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local wide = camera.ViewportSize.X >= 790 and not Input.TouchEnabled
	local t = if game:GetService("GuiService").ReducedMotionEnabled then 0 else os.clock() * 0.17
	local eye = v(-5.5 + 1.2 * math.sin(t), 7.7 + 0.3 * math.cos(t), 13.8)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.FieldOfView = 63
	camera.CFrame = CFrame.lookAt(eye, v(if wide then 8.8 else 0, 7, -10))
end)

local function updateTint(s: any)
	local key = if not active
		then "dry"
		elseif s.down then "down"
		elseif s.wet then "wet"
		elseif s.near then "near"
		else "dry"
	if previousTint == key then
		return
	end
	previousTint = key
	TweenService:Create(tint, TweenInfo.new(0.32), {
		TintColor = if key == "down"
			then Color3.fromRGB(255, 150, 150)
			elseif key == "wet" then Color3.fromRGB(164, 220, 255)
			elseif key == "near" then Color3.fromRGB(255, 220, 188)
			else Color3.new(1, 1, 1),
		Saturation = if key == "down" then -0.68 else 0,
	}):Play()
end

local function onState(s: any)
	active = s.playing and s.phase == "Playing"
	down = s.down
	Effects.active(active)
	if phase ~= s.phase then
		phase = s.phase
		if phase == "Lobby" or phase == "Countdown" then
			showingLobby = true
		elseif showingLobby then
			view(if active then v(0, 4, -24) else v(0, 4, 0))
		end
	end
	updateTint(s)
	ui:update(s)
end

-- Rescue prompts belong to the other players, never to their wearer.
Prompts.PromptShown:Connect(function(prompt)
	if prompt.Name == "Rescue" and prompt:GetAttribute("Owner") == player.UserId then
		prompt.Enabled = false
	end
end)
Input.InputBegan:Connect(function(event, processed)
	if processed or Input:GetFocusedTextBox() or ui:isKeypadOpen() then
		return
	end
	if event.KeyCode == Enum.KeyCode.Q or event.KeyCode == Enum.KeyCode.ButtonR2 then
		send("Throw", nil)
	end
end)

remote.OnClientEvent:Connect(function(kind: string, arg: any, digit: string?)
	if kind == "State" then
		onState(arg)
	elseif kind == "Notice" then
		ui:toast(arg)
	elseif kind == "Keypad" then
		ui:keypad()
	elseif kind == "RetryCode" then
		ui:retryCode()
	elseif kind == "Close" then
		ui:closeKeypad()
	elseif kind == "Photo" and digit then
		ui:photo(arg, digit)
	elseif kind == "Face" then
		view(arg)
	end
end)

if RunService:IsStudio() then
	print(`[{Project.name}] Client ready`)
end
