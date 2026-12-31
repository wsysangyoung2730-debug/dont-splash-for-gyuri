--!strict
-- World-space Foley. The built-in effects are available in local places too.
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local VRService = game:GetService("VRService")
local ImpactZone = require(script.Parent:WaitForChild("ImpactZone"))
local cues = ReplicatedStorage:WaitForChild("WaveCues") :: RemoteEvent
local player = Players.LocalPlayer
local Effects = {}
local enabled = false
local motion = true
local mix = Instance.new("SoundGroup")
mix.Name = "PoolEffects"
mix.Parent = game:GetService("SoundService")
local room = Instance.new("ReverbSoundEffect")
room.DecayTime = 1.25
room.Density, room.Diffusion = 0.84, 0.78
room.WetLevel, room.DryLevel = -19, 0
room.Parent = mix

local sounds: { [string]: string } = {
	water = "impact_water.mp3",
	skip = "impact_water.mp3",
	wave = "action_swim.mp3",
	air = "action_falling.ogg",
	thud = "impact_explosion_03.mp3",
}
local bank: { [string]: Sound } = {}
local preload: { Instance } = {}
for key, file in sounds do
	local clip = Instance.new("Sound")
	clip.Name = "Wave_" .. key
	clip.SoundId = "rbxasset://sounds/" .. file
	clip.RollOffMode = Enum.RollOffMode.LinearSquare
	clip.RollOffMinDistance, clip.RollOffMaxDistance = 14, 95
	clip.SoundGroup = mix
	bank[key] = clip
	table.insert(preload, clip)
end
task.spawn(function()
	ContentProvider:PreloadAsync(preload, function(asset, status)
		if status ~= Enum.AssetFetchStatus.Success then
			warn("Wave effect unavailable", asset, status)
		end
	end)
end)

local emitters = Instance.new("Folder")
emitters.Name = "LocalWaveEffects"
emitters.Parent = workspace
local function emitter(name: string, point: Vector3): BasePart
	local p = Instance.new("Part")
	p.Name, p.Position, p.Size = name, point, Vector3.one * 0.2
	p.Anchored, p.Transparency, p.CastShadow = true, 1, false
	p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
	p.Parent = emitters
	Debris:AddItem(p, 2.6)
	return p
end

local function play(
	p: BasePart,
	key: string,
	pitch: number,
	gain: number,
	seconds: number,
	start: number
): Sound
	local s = bank[key]:Clone()
	s.PlaybackSpeed, s.Volume, s.TimePosition = pitch, gain, start
	if key == "thud" then
		-- Keep just the pressure impulse below the bright water transient.
		local eq = Instance.new("EqualizerSoundEffect")
		eq.HighGain, eq.MidGain, eq.LowGain = -48, -18, 2
		eq.Parent = s
	end
	s.Parent = p
	s:Play()
	-- Moving layers have a single envelope driven by the dash clock.
	if key == "wave" or key == "air" then
		return s
	end
	local fade = math.min(seconds * 0.45, 0.36)
	task.delay(seconds - fade, function()
		if s.Parent then
			TweenService:Create(s, TweenInfo.new(fade), { Volume = 0 }):Play()
		end
	end)
	return s
end

local function reduceMotion(): boolean
	return GuiService.ReducedMotionEnabled or VRService.VREnabled
end

-- Small entry crowns at the feet and pebble. The server's larger spray
-- and wing trails belong to the hunter and start later, at the breach.
local function splash(p: BasePart, stone: boolean)
	if reduceMotion() then
		return
	end
	local spray = Instance.new("ParticleEmitter")
	spray.Name = "EntrySpray"
	spray.Texture = "rbxasset://textures/particles/SquareParticle.png"
	spray.Rate = 0
	spray.Orientation = Enum.ParticleOrientation.VelocityParallel
	spray.Squash = NumberSequence.new(1.2, 0.35)
	spray.Color = ColorSequence.new(
		Color3.new(1, 1, 1),
		if stone then Color3.fromRGB(255, 201, 88) else Color3.fromRGB(108, 237, 252)
	)
	spray.LightEmission = 0.42
	spray.Size = NumberSequence.new(if stone then 0.16 else 0.23, 0.04)
	spray.Transparency = NumberSequence.new(0.06, 0.92)
	spray.SpreadAngle = Vector2.new(59, 59)
	spray.Speed = if stone then NumberRange.new(9, 14) else NumberRange.new(11, 19)
	spray.Acceleration = Vector3.new(0, -75, 0)
	spray.Lifetime = NumberRange.new(0.24, 0.46)
	spray.Parent = p
	spray:Emit(if stone then 12 else 26)
end

type Rush = {
	channel: number,
	source: BasePart,
	to: Vector3,
	from: Vector3,
	start: number,
	duration: number,
	wind: Sound,
	foam: Sound,
	nextStroke: number,
}
local rushes: { Rush } = {}
local strokes = { 0.26, 0.52, 0.72, 0.87 }
local impulse, shakeStart = 0, 0
local last: { [string]: { at: number, point: Vector3 } } = {}
local function shake(strength: number)
	if not motion or reduceMotion() then
		return
	end
	impulse, shakeStart = strength, os.clock()
end

-- The cue's timestamp lets a late packet catch up without delaying the hit.
cues.OnClientEvent:Connect(
	function(
		kind: string,
		point: Vector3,
		span: number,
		stamp: number,
		target: Vector3?,
		channel: number,
		slot: number?
	)
		local camera = workspace.CurrentCamera
		if not camera or not enabled then
			return
		end
		-- A stone diverts the entire pack, even if it lands outside earshot.
		if kind == "Stone" then
			ImpactZone.clear(channel)
			for i = #rushes, 1, -1 do
				if rushes[i].channel == channel then
					rushes[i].source:Destroy()
					table.remove(rushes, i)
				end
			end
		end
		local age = math.max(0, workspace:GetServerTimeNow() - stamp)
		local distance = (point - camera.CFrame.Position).Magnitude
		if target and slot and (kind == "Breach" or kind == "Land") then
			if span <= age then
				return
			end
			-- Mark every ray before throttling its audio. A distant launch
			-- can still land at the listener's feet.
			if (target - camera.CFrame.Position).Magnitude <= 95 then
				ImpactZone.mark(emitters, target, channel, slot, kind == "Land", stamp, span)
			end
		end
		if age > 0.55 or distance > 95 then
			return
		end
		-- Coalesce a pack's strike, keeping unrelated splashes audible in co-op.
		local origin = target or point
		local previous = last[kind]
		if previous and stamp - previous.at < 0.24 and (origin - previous.point).Magnitude < 7 then
			return
		end
		last[kind] = { at = stamp, point = origin }
		local p = emitter(kind, point)
		if kind == "Stone" then
			splash(p, true)
			play(p, "water", 1.85, 0.36, 0.57, 0)
		elseif kind == "Splash" then
			splash(p, false)
			play(p, "water", 1.1, 0.52, 0.72, 0)
		elseif kind == "Breach" and target and span > age then
			play(p, "water", 0.72, 0.62, 0.86, 0)
			play(p, "thud", 0.62, 0.25, 0.48, 0)
			local air = play(p, "air", 0.66, 0.04, span - age + 0.1, 1.2)
			local wash = play(p, "wave", 1.3, 0.12, span - age + 0.16, 0.28)
			table.insert(rushes, {
				channel = channel,
				source = p,
				from = point,
				to = target,
				start = stamp,
				duration = span,
				wind = air,
				foam = wash,
				nextStroke = 1,
			})
			shake(0.13 * math.clamp(1 - distance / 65, 0, 1))
		elseif kind == "Land" then
			play(p, "water", 0.91, 0.65, 1.45, 0.05)
			play(p, "thud", 0.8, 0.31, 0.55, 0)
			shake(0.26 * math.clamp(1 - distance / 48, 0, 1))
		end
	end
)

local function offset(v: Vector3)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.CameraOffset = v
	end
end

RunService:BindToRenderStep("WaveApproach", Enum.RenderPriority.Camera.Value - 1, function()
	if impulse > 0 then
		local t = (os.clock() - shakeStart) / 0.29
		if t >= 1 then
			impulse = 0
			offset(Vector3.zero)
		else
			offset(Vector3.new(math.sin(31 * t), math.sin(47 * t), 0) * (impulse * (1 - t) ^ 2))
		end
	end
	if not enabled then
		return
	end
	local now = workspace:GetServerTimeNow()
	ImpactZone.step(now, reduceMotion())
	for index = #rushes, 1, -1 do
		local r = rushes[index]
		local u = math.clamp((now - r.start) / r.duration, 0, 1)
		r.source.Position = r.from:Lerp(r.to, u * u * (2 - u))
		r.wind.PlaybackSpeed = 0.66 + u * 1.15
		r.wind.Volume = (0.13 + 0.85 * u * u) * math.min(1, (1 - u) * 8)
		r.foam.PlaybackSpeed = 1.3 + 0.6 * u
		r.foam.Volume = (0.3 + 0.7 * u) * math.min(1, (1 - u) * 8)
		-- Short wing strikes accelerate with the wake. On a late frame skip
		-- expired strokes instead of stacking them on impact.
		while strokes[r.nextStroke] and u >= strokes[r.nextStroke] do
			local at = strokes[r.nextStroke]
			if u - at < 0.11 then
				play(r.source, "skip", 1.15 + at * 0.86, 0.14 + at * 0.24, 0.16, 0.035)
			end
			r.nextStroke += 1
		end
		if u >= 1 then
			r.wind:Stop()
			r.foam:Stop()
			table.remove(rushes, index)
		end
	end
end)

function Effects.active(value: boolean)
	if value == enabled then
		return
	end
	enabled = value
	if not value then
		ImpactZone.clear()
		table.clear(rushes)
		table.clear(last)
		emitters:ClearAllChildren()
		impulse = 0
		offset(Vector3.zero)
	end
end

function Effects.settings(sound: number, shakeOn: boolean)
	motion = shakeOn
	mix.Volume = sound
end

return Effects
