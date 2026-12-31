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

-- The long perimeter stays dry through every tide. Aim at each center,
-- including the sideways jumps in the final locks.
local outer = {
	{ 0, 322 },
	{ -6, 332 },
	{ -15, 341 },
	{ -24, 350 },
	{ -32, 358 },
	{ -40, 366 },
	{ -46, 374 },
	{ -46, 384 },
	{ -46, 394 },
	{ -46, 404 },
	{ -46, 414 },
	{ -40, 422 },
	{ -32, 429 },
	{ -24, 436 },
	{ -15, 445 },
	{ -6, 454 },
	{ 0, 464 },
	{ 0, 477 },
	{ 0, 496 },
	{ 6, 506 },
	{ 15, 515 },
	{ 26, 519 },
	{ 36, 524 },
	{ 43, 532 },
	{ 43, 542 },
	{ 36, 550 },
	{ 26, 555 },
	{ 15, 559 },
	{ 6, 568 },
	{ 0, 578 },
	{ -6, 588 },
	{ -15, 597 },
	{ -26, 601 },
	{ -36, 606 },
	{ -43, 614 },
	{ -43, 624 },
	{ -36, 632 },
	{ -26, 637 },
	{ -15, 641 },
	{ -6, 650 },
	{ 0, 660 },
	{ 0, 673 },
}
for _, point in outer do
	table.insert(route, { 0, point[1], point[2] })
end

-- Confirm real, loaded, advancing 3D voices, not just server messages.
local heard: { [string]: boolean } = {}
local voices = workspace:WaitForChild("LocalWaveEffects")
voices.DescendantAdded:Connect(function(voice)
	if not voice:IsA("Sound") then
		return
	end
	task.wait(0.06)
	local owner = voice.Parent
	if owner and voice.IsLoaded and voice.Playing and voice.TimePosition > 0 then
		heard[owner.Name .. voice.Name] = true
	end
end)
if not player:GetAttribute("RunRoute") then
	player:GetAttributeChangedSignal("RunRoute"):Wait()
end
for _, key in
	{
		"StoneWave_water",
		"SplashWave_water",
		"BreachWave_water",
		"BreachWave_air",
		"BreachWave_thud",
		"BreachWave_wave",
		"BreachWave_skip",
		"LandWave_water",
		"LandWave_thud",
	}
do
	assert(heard[key], "[Audio] FAIL missing playback of " .. key)
end
print("[Audio] PASS nine spatial voice checks")
local character = player.Character or player.CharacterAdded:Wait()
local root = character:WaitForChild("HumanoidRootPart") :: BasePart
local humanoid = character:WaitForChild("Humanoid") :: Humanoid
local step, jumping, airborne = 1, false, false
local deadline = os.clock() + 90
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
		assert(progress >= 668 and progress <= 680, "[Crossing] FAIL missed final deck")
		print("[Crossing] PASS " .. tostring(#route) .. " jumps across six channels without water")
		return
	end
	local offset = Vector3.new(target[2] - pos.X, 0, -math.max(0.5, target[3] - progress))
	humanoid:Move(offset.Unit, false)
	local ready = if target[1] == 0 then offset.Magnitude <= 9.9 else progress >= target[1]
	if grounded and not airborne and ready then
		jumping = true
		humanoid.Jump = true
	end
end)
