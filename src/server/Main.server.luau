--!strict
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Project = require(ReplicatedStorage.Shared.Project)
local Match = require(script.Parent.Match)
Match.start()

if RunService:IsStudio() then
	print(`[{Project.name}] Server ready`)
end
