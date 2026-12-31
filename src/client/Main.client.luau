--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Project = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Project"))

if RunService:IsStudio() then
	print(`[{Project.name}] Client ready`)
end
