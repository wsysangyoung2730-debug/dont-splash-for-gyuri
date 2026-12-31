--!strict
-- Drive the ordinary character at normal speed, using movement and jump only.
-- Run the dry route after the server finishes the isolated checks.
local player = game:GetService("Players").LocalPlayer
local run = game:GetService("RunService")
if not run:IsStudio() then
	return
end

-- Take-off distance down the course, lateral target and next landing center.
local route = {
	{ 29, 0, 39 },
	{ 41, -6, 50.5 },
	{ 52.5, -11, 62.5 },
	{ 64.5, -6, 74 },
	{ 76, -6, 90 },
	{ 96, -5, 106 },
	{ 108, -10, 117 },
	{ 118.5, -14, 128 },
	{ 130, -9, 139 },
	{ 140, -5, 148 },
	{ 150, -5, 160 },
	-- Stay on the high left lane at the tidal split.
	{ 168, 0, 178 },
	{ 180, -6, 189 },
	{ 191, -11, 200 },
	{ 202, -6, 211 },
	{ 212, 0, 220 },
	{ 222, 0, 234 },
	-- Take the right breakaway, then cross left to avoid the low tiles.
	{ 240, 0, 250 },
	{ 252, 6, 261 },
	{ 262.5, 0, 272 },
	{ 274, -6, 283 },
	{ 284, 0, 292 },
	{ 294, 0, 303 },
}

if not player:GetAttribute("RunRoute") then
	player:GetAttributeChangedSignal("RunRoute"):Wait()
end
local character = player.Character or player.CharacterAdded:Wait()
local root = character:WaitForChild("HumanoidRootPart") :: BasePart
local humanoid = character:WaitForChild("Humanoid") :: Humanoid
local step, jumping, airborne = 1, false, false
local deadline = os.clock() + 40
local function stop()
	run:UnbindFromRenderStep("CrossingTest")
	humanoid:Move(Vector3.zero)
end

run:BindToRenderStep("CrossingTest", Enum.RenderPriority.Character.Value + 1, function()
	local pos = root.Position
	local progress = -pos.Z
	if os.clock() > deadline or root.Anchored or pos.Y < 1.3 then
		stop()
		error(
			string.format("[Crossing] FAIL jump %d at %.2f, %.2f, %.2f", step, pos.X, pos.Y, pos.Z)
		)
	end
	local grounded = humanoid.FloorMaterial ~= Enum.Material.Air
	if jumping and not grounded then
		airborne = true
	elseif airborne and grounded then
		step += 1
		jumping, airborne = false, false
	end
	local target = route[step]
	if not target then
		stop()
		assert(progress >= 298 and progress <= 310, "[Crossing] FAIL missed final deck")
		print("[Crossing] PASS 23 jumps across four channels without water")
		return
	end
	local offset = Vector3.new(target[2] - pos.X, 0, -math.max(0.5, target[3] - progress))
	humanoid:Move(offset.Unit, false)
	if grounded and not airborne and progress >= target[1] then
		jumping = true
		humanoid.Jump = true
	end
end)
