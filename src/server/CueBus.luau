--!strict
-- Server stamps the instant of impact. Only presentation data travels to clients.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local cues = Instance.new("RemoteEvent")
cues.Name = "WaveCues"
cues.Parent = ReplicatedStorage

local CueBus = {}

function CueBus.emit(kind: string, point: Vector3, duration: number, target: Vector3?)
	cues:FireAllClients(kind, point, duration, workspace:GetServerTimeNow(), target)
end

return CueBus
