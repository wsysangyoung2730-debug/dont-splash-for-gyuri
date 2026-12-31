--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Project = require(ReplicatedStorage.Shared.Project)

if RunService:IsStudio() then
	print(`[{Project.name}] Server ready`)
end
