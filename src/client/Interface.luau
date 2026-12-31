--!strict

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")
local Input = game:GetService("UserInputService")

local Project =
	require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Project"))
local RunService = game:GetService("RunService")
local Interface = {}

local navy = Color3.fromRGB(7, 21, 34)
local steel = Color3.fromRGB(25, 48, 63)
local line = Color3.fromRGB(60, 99, 112)
local white = Color3.fromRGB(239, 250, 248)
local muted = Color3.fromRGB(169, 199, 207)
local mint = Color3.fromRGB(104, 245, 208)
local amber = Color3.fromRGB(255, 201, 106)
local coral = Color3.fromRGB(255, 118, 98)
local center = Vector2.new(0.5, 0.5)
local xy = UDim2.fromOffset

local modes = {
	{
		id = "Easy",
		name = "쉬움",
		details = "수로당 1마리    /    복귀 5회    /    6분",
	},
	{
		id = "Normal",
		name = "일반",
		details = "수로당 2마리    /    복귀 3회    /    5분",
	},
	{
		id = "Hard",
		name = "어려움",
		details = "수로당 3마리    /    복귀 1회    /    4분",
	},
}

local routeHints = {
	"노란 원을 보면 발판으로 점프!",
	"주황 발판은 밟으면 가라앉아요.",
	"물이 차면 청록 발판을 피하세요.",
	"청록은 수위, 주황은 침하에 주의!",
	"물이 차면 바깥 고리로 돌아가세요.",
	"수문을 돌아 가운데에서 만나요.",
}

local tides: { [string]: { name: string, next: string, level: number, color: Color3 } } = {
	Low = { name = "수위 낮음", next = "상승", level = 1, color = mint },
	Rising = { name = "수위 상승", next = "최고 수위", level = 3, color = amber },
	High = { name = "수위 높음", next = "하강", level = 4, color = coral },
	Falling = { name = "수위 하강", next = "최저 수위", level = 2, color = amber },
}

local function clock(seconds: number)
	local t = math.max(0, math.floor(seconds))
	return string.format("%02d:%02d", math.floor(t / 60), t % 60)
end

local function round(object: GuiObject, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
end

local function outline(object: GuiObject, color: Color3)
	local edge = Instance.new("UIStroke")
	edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	edge.Color = color
	edge.Parent = object
	return edge
end

local function box(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3,
	radius: number?
)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Position = xy(x, y)
	frame.Size = xy(w, h)
	frame.BackgroundColor3 = color
	frame.BorderSizePixel = 0
	if radius then
		round(frame, radius)
	end
	frame.Parent = parent
	return frame
end

local function label(
	parent: Instance,
	title: string,
	x: number,
	y: number,
	w: number,
	h: number,
	size: number,
	color: Color3,
	align: Enum.TextXAlignment?,
	font: Enum.Font?
)
	local item = Instance.new("TextLabel")
	item.BackgroundTransparency = 1
	item.Font = font or Enum.Font.GothamBold
	item.TextSize = size
	item.Position = xy(x, y)
	item.Size = xy(w, h)
	item.TextColor3 = color
	item.TextXAlignment = align or Enum.TextXAlignment.Left
	item.TextTruncate = Enum.TextTruncate.AtEnd
	item.AutoLocalize = false
	item.Text = title
	item.Parent = parent
	return item
end

local function button(
	parent: GuiObject,
	title: string,
	x: number,
	y: number,
	w: number,
	h: number,
	action: () -> ()
)
	local item = Instance.new("TextButton")
	item.Name = "Action"
	item.AutoLocalize = false
	item.Text = title
	item.Font = Enum.Font.GothamBold
	item.TextSize = 16
	item.Position = xy(x, y)
	item.Size = xy(w, h)
	item.TextColor3 = navy
	item.BackgroundColor3 = mint
	item.BorderSizePixel = 0
	round(item, 8)
	item.Activated:Connect(function()
		action()
	end)
	item.Parent = parent
	return item
end

local function style(item: TextButton, active: boolean, accent: Color3?)
	item.BackgroundColor3 = if active then accent or mint else steel
	item.TextColor3 = if active then navy else muted
end

-- Transparent rings and a rotating sweep form the station's sonar emblem.
local function sonar(parent: Frame)
	local dial = box(parent, "Sonar", 20, 20, 44, 44, steel, 24)
	outline(dial, mint)
	for _, d in { 14, 30 } do
		local ring = box(dial, "Range", 22 - d / 2, 22 - d / 2, d, d, navy, 20)
		ring.BackgroundTransparency = 1
		outline(ring, line)
	end
	box(dial, "Echo", 25, 9, 5, 5, amber, 4)
	local arm = box(dial, "Rotor", 0, 0, 44, 44, navy)
	arm.BackgroundTransparency = 1
	box(arm, "Sweep", 21, 1, 2, 21, mint)
	box(arm, "Center", 19, 19, 6, 6, mint, 4)
	TweenService:Create(
		arm,
		TweenInfo.new(4, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1),
		{ Rotation = 360 }
	):Play()
end

local function showRoster(roster: { any }, rows: { Frame })
	for index, row in rows do
		local member = roster[index]
		local name = row:FindFirstChild("NameLabel") :: TextLabel
		local status = row:FindFirstChild("Status") :: TextLabel
		name.Text = if member then member.name else "빈자리"
		name.TextColor3 = if member then white else line
		status.Text = if not member
			then ""
			elseif member.host then "방장"
			elseif member.ready then "준비"
			else "대기"
		status.TextColor3 = if member and member.host
			then amber
			elseif member and member.ready then mint
			else muted
	end
end

local function lobbyView(root: Frame, send: (string, string?) -> ())
	local host, available = false, false
	sonar(root)
	label(root, "CO-OP   /   1–4", 78, 14, 160, 17, 12, mint, nil, Enum.Font.Code)
	label(root, "해무 관측소", 76, 30, 190, 38, 29, white)
	label(
		root,
		"v" .. Project.version,
		237,
		16,
		81,
		16,
		13,
		muted,
		Enum.TextXAlignment.Right,
		Enum.Font.Code
	)
	label(root, "물소리가 나면 추격자가 깨어나요.", 20, 75, 302, 21, 14, amber)
	box(root, "Rule", 20, 107, 300, 1, steel)
	local party = label(root, "", 20, 117, 140, 20, 14, white)
	local personalBest = label(root, "", 143, 117, 177, 20, 13, amber, Enum.TextXAlignment.Right)
	local rows = {}
	for i = 1, 4 do
		local row = box(
			root,
			"Crew" .. i,
			20 + (i - 1) % 2 * 154,
			144 + math.floor((i - 1) / 2) * 30,
			146,
			26,
			steel,
			5
		)
		label(row, "", 8, 0, 94, 26, 13, white).Name = "NameLabel"
		label(row, "", 102, 0, 36, 26, 12, mint, Enum.TextXAlignment.Right).Name = "Status"
		table.insert(rows, row)
	end
	local choices = {}
	for i, mode in modes do
		local option = button(root, mode.name, 20 + (i - 1) * 102, 214, 96, 36, function()
			if host then
				send("Vote", mode.id)
			end
		end)
		option.TextSize = 15
		table.insert(choices, option)
	end
	local description = label(root, "", 20, 254, 300, 23, 14, muted, Enum.TextXAlignment.Center)
	local action = button(root, "", 20, 320, 300, 45, function()
		if not host then
			send("Ready", nil)
		elseif available then
			send("Start", nil)
		end
	end)
	action.TextSize = 18
	return function(s: any)
		host, available = s.host, s.canStart
		party.Text = string.format("탐사대   %d / 4", #s.roster)
		personalBest.Text = if (s.best or 0) > 0 then "최단 기록   " .. clock(s.best) else ""
		showRoster(s.roster, rows)
		for i, option in choices do
			local selected = s.mode == modes[i].id
			style(option, selected)
			option.Interactable = host
			if selected then
				description.Text = modes[i].details
			end
		end
		action.Interactable = not host or available
		style(action, action.Interactable, if not host and s.ready then amber else mint)
		action.Text = if host
			then (if available then "탐사 시작   →" else "대원 준비 대기 중")
			elseif s.ready then "준비 취소"
			else "준비 완료"
	end
end

local function keyMap()
	local digits: { [string]: string } = {}
	for index, word in
		{ "Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine" }
	do
		digits[word] = tostring(index - 1)
		digits["Keypad" .. word] = tostring(index - 1)
	end
	return digits
end

-- Render only the photos the server has already shared. Submit as a string to preserve zeros.
local function lockView(root: Frame, send: (string, string?) -> ())
	local value = ""
	local align = Enum.TextXAlignment.Center
	label(root, "출구 암호", 17, 9, 108, 36, 19, white)
	local remaining = label(root, "", 127, 9, 79, 36, 19, white, align, Enum.Font.Code)
	remaining.Name = "Remaining"
	local feedback = label(root, "", 15, 333, 270, 24, 14, coral, align)
	feedback.Name = "Feedback"
	local function close()
		root.Visible = false
		value = ""
	end
	style(button(root, "닫기", 218, 8, 63, 36, close), false)
	local clues = label(root, "", 18, 46, 264, 23, 14, mint, align)
	local display = box(root, "Display", 17, 73, 266, 47, steel, 6)
	local digits = label(display, "", 0, 0, 266, 47, 32, white, align, Enum.Font.Code)
	local submit: TextButton
	local function draw()
		local result = {}
		local padded = value .. string.rep("-", 4 - #value)
		for i = 1, 4 do
			table.insert(result, padded:sub(i, i))
		end
		digits.Text = table.concat(result, "  ")
		submit.Interactable = #value == 4
		style(submit, #value == 4)
	end
	local function key(token: string)
		if not root.Visible then
			return
		end
		if token == "지움" then
			value = value:sub(1, -2)
		elseif token == "입력" then
			if #value == 4 then
				feedback.Text = ""
				send("Code", value)
			end
		elseif #value < 4 then
			value ..= token
		end
		draw()
	end
	for i, token in { "1", "2", "3", "4", "5", "6", "7", "8", "9", "지움", "0", "입력" } do
		local b = button(
			root,
			token,
			17 + (i - 1) % 3 * 91,
			130 + math.floor((i - 1) / 3) * 51,
			84,
			45,
			function()
				key(token)
			end
		)
		b.BackgroundColor3 = steel
		b.TextColor3 = if token == "지움" then amber else white
		if token == "입력" then
			submit = b
		elseif #token == 1 then
			b.TextSize = 21
		end
	end
	local mapped = keyMap()
	local keyboard = Input.InputBegan:Connect(function(event, processed)
		if processed or not root.Visible or Input:GetFocusedTextBox() then
			return
		end
		local code = event.KeyCode.Name
		if mapped[code] then
			key(mapped[code])
		elseif code == "Backspace" then
			key("지움")
		elseif code == "Return" or code == "KeypadEnter" then
			key("입력")
		elseif code == "X" or code == "ButtonB" then
			close()
		end
	end)
	root.Destroying:Connect(function()
		keyboard:Disconnect()
	end)
	return function(collected: string)
		value = ""
		feedback.Text = ""
		clues.Text = "기둥 01 → 04     " .. table.concat(string.split(collected, ""), "   ")
		draw()
		root.Visible = true
	end,
		close,
		function()
			if root.Visible then
				value = ""
				feedback.Text = "암호가 달라요. 01번부터 다시 입력하세요."
				draw()
			end
		end,
		function(seconds: number)
			remaining.Text = clock(seconds)
			remaining.TextColor3 = if seconds <= 30 then coral else white
		end
end

local function viewfinder(parent: Frame)
	local flash = box(parent, "Flash", 0, 0, 0, 0, white)
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundTransparency = 1
	local frame = box(parent, "Viewfinder", 0, 0, 216, 134, navy)
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = center
	-- Keep the pillar interaction prompt and overhead markers visible.
	frame.Position = UDim2.fromScale(0.5, 0.74)
	local scale = Instance.new("UIScale")
	scale.Parent = frame
	local function fit()
		scale.Scale =
			math.clamp(math.min(parent.AbsoluteSize.Y / 360, parent.AbsoluteSize.X / 360), 0.55, 1)
	end
	parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	for _, x in { 0, 1 } do
		for _, y in { 0, 1 } do
			box(frame, "Line", x * 192, y * 131, 24, 3, mint)
			box(frame, "Line", x * 213, y * 110, 3, 24, mint)
		end
	end
	local card = box(frame, "Negative", 41, 9, 134, 116, navy, 9)
	card.BackgroundTransparency = 0.1
	local name = label(card, "", 0, 10, 134, 22, 15, mint, Enum.TextXAlignment.Center)
	local digit =
		label(card, "", 0, 30, 134, 76, 63, white, Enum.TextXAlignment.Center, Enum.Font.Code)
	local count = 0
	frame.Visible = false
	return function(index: number?, numberText: string?)
		count += 1
		local current = count
		frame.Visible = index ~= nil
		if not index or not numberText then
			return
		end
		flash.BackgroundTransparency = 0.32
		TweenService:Create(flash, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
		name.Text = string.format("기둥   %02d / 04", index)
		digit.Text = numberText
		task.delay(1.35, function()
			if count == current then
				frame.Visible = false
			end
		end)
	end
end

-- Show the most urgent request. Rotate just the compass relative to the
-- camera yaw, so looking down or turning around never inverts left and right.
local function rescueGuide(panel: Frame, warning: TextLabel)
	local dial = box(panel, "Bearing", 7, 5, 26, 26, steel, 13)
	local pointer = box(dial, "Arrow", 0, 0, 26, 26, steel)
	pointer.BackgroundTransparency = 1
	local left = box(pointer, "Left", 7, 5, 3, 11, amber, 1)
	local right = box(pointer, "Right", 16, 5, 3, 11, amber, 1)
	left.Rotation, right.Rotation = 43, -43
	box(pointer, "Stem", 12, 6, 2, 15, amber, 1)
	local countdown = label(panel, "", 219, 0, 62, 36, 15, amber, Enum.TextXAlignment.Right)
	countdown.Name = "RescueTime"
	local target: Vector3? = nil
	local deadline = 0
	local name = ""
	local lastDistance, lastSecond = -1, -1
	local function orient()
		local point = target
		if not point then
			return
		end
		local camera = workspace.CurrentCamera
		local character = Players.LocalPlayer.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not camera or not root or not root:IsA("BasePart") then
			return
		end
		local delta = point - root.Position
		local side = camera.CFrame.RightVector
		local distance = math.ceil(delta.Magnitude)
		local seconds = math.max(0, math.ceil(deadline - os.clock()))
		local heading = Vector3.new(side.Z, 0, -side.X)
		pointer.Rotation = math.deg(math.atan2(delta:Dot(side), delta:Dot(heading)))
		if lastDistance ~= distance then
			lastDistance = distance
			warning.Text = if distance <= 12
				then "구조 가능   ·   " .. name
				else string.format("%d스터드   ·   %s", distance, name)
		end
		if lastSecond ~= seconds then
			lastSecond = seconds
			countdown.Text = tostring(seconds) .. "초"
			countdown.TextColor3 = if seconds <= 5 then coral else amber
		end
	end
	local render = RunService.RenderStepped:Connect(orient)
	panel.Destroying:Connect(function()
		render:Disconnect()
	end)
	return function(member: any)
		local show = member ~= nil
		dial.Visible, countdown.Visible = show, show
		warning.Position = xy(if show then 41 else 6, 0)
		warning.Size = xy(if show then 196 else 280, 36)
		warning.TextXAlignment = if show
			then Enum.TextXAlignment.Left
			else Enum.TextXAlignment.Center
		if show then
			target = member.rescueAt
			deadline = os.clock() + member.remaining
			if name ~= member.name then
				name, lastDistance = member.name, -1
			end
			orient()
		else
			target = nil
			lastDistance, lastSecond = -1, -1
		end
	end
end

function Interface.new(send: (string, string?) -> (), settings: (number, boolean) -> ())
	local gui = Instance.new("ScreenGui")
	gui.Name = "ObservatoryHUD"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 5
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.AutoLocalize = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	task.spawn(function()
		for _ = 1, 12 do
			if
				pcall(function()
					StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
				end)
			then
				break
			end
			task.wait(0.5)
		end
	end)

	local root = box(gui, "SafeArea", 0, 0, 0, 0, navy)
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	local scales: { [Frame]: UIScale } = {}
	local function panel(name: string, w: number, h: number, z: number)
		local p = box(root, name, 0, 0, w, h, navy, 12)
		p.AnchorPoint = center
		p.Position = UDim2.fromScale(0.5, 0.5)
		p.BackgroundTransparency = 0.06
		p.Visible = false
		p.ZIndex = z
		outline(p, line)
		local scale = Instance.new("UIScale")
		scale.Parent = p
		scales[p] = scale
		return p
	end
	local mid = Enum.TextXAlignment.Center
	local lobby = panel("Lobby", 340, 382, 3)
	local levelIndex, shake = 1, true
	local gains = { 1, 0.45, 0 }
	local badges = { "효과음    100%", "효과음    45%", "효과음    끔" }
	local volume: TextButton
	local motion: TextButton
	local function refresh()
		local reduced = game:GetService("GuiService").ReducedMotionEnabled
			or game:GetService("VRService").VREnabled
		local on = shake and not reduced
		volume.Text = badges[levelIndex]
		motion.Text = if reduced
			then "화면 흔들림    제한"
			elseif on then "화면 흔들림    켬"
			else "화면 흔들림    끔"
		motion.Interactable = not reduced
		settings(gains[levelIndex], shake)
	end
	volume = button(lobby, "", 20, 280, 146, 30, function()
		levelIndex = levelIndex % #gains + 1
		refresh()
	end)
	motion = button(lobby, "", 174, 280, 146, 30, function()
		shake = not shake
		refresh()
	end)
	for _, option in { volume, motion } do
		option.TextSize = 13
		style(option, false)
	end
	game:GetService("GuiService"):GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(refresh)
	refresh()
	local drawLobby = lobbyView(lobby, send)
	local mission = panel("Mission", 246, 66, 1)
	local routeBars = {}
	for i = 1, #routeHints do
		local width = 222 / #routeHints
		table.insert(
			routeBars,
			box(mission, "Route" .. i, 14 + (i - 1) * width, 58, width - 4, 3, steel, 1)
		)
	end
	mission.AnchorPoint = Vector2.zero
	mission.Position = xy(10, 8)
	local stage = label(mission, "", 14, 8, 122, 22, 16, mint)
	local checkpoint = label(mission, "", 126, 8, 106, 22, 13, muted, Enum.TextXAlignment.Right)
	local tide = panel("Tide", 202, 56, 1)
	local meter = {}
	for i = 1, 4 do
		local h = 6 + i * 6
		table.insert(meter, box(tide, "Level" .. i, 7 + i * 8, 43 - h, 5, h, steel, 2))
	end
	local level = label(tide, "", 57, 5, 133, 23, 16, mint)
	local prediction = label(tide, "", 57, 27, 136, 23, 14, white)
	local hint = label(mission, "", 14, 32, 221, 24, 14, white)
	local watch = panel("Watch", 110, 66, 1)
	watch.AnchorPoint = Vector2.new(1, 0)
	watch.Position = UDim2.new(1, -10, 0, 8)
	local timer = label(watch, "", 0, 4, 110, 33, 26, white, mid, Enum.Font.Code)
	local lives = label(watch, "", 0, 36, 110, 21, 14, mint, mid)
	local photos = panel("Photos", 193, 50, 1)
	local snapshots = {}
	for i = 1, 4 do
		local negative = box(photos, "Photo" .. i, 7 + (i - 1) * 46, 6, 41, 38, steel, 6)
		table.insert(snapshots, label(negative, "-", 0, 0, 41, 38, 25, mint, mid, Enum.Font.Code))
	end
	local cast = panel("Throw", 134, 50, 1)
	local throw = button(cast, "", 0, 0, 134, 50, function()
		send("Throw", nil)
	end)
	throw.TextSize = 14
	local danger = panel("Alert", 292, 36, 1)
	local warning = label(danger, "", 6, 0, 280, 36, 15, amber, mid)
	local guide = rescueGuide(danger, warning)
	local shield = box(watch, "Protection", 6, 60, 98, 3, mint, 1)
	local downed = panel("Rescue", 300, 125, 3)
	local rescue = label(downed, "", 0, 10, 300, 26, 20, coral, mid)
	local advise = label(downed, "", 0, 36, 300, 22, 14, muted, mid)
	local revive = button(downed, "", 16, 68, 268, 42, function()
		send("Recover", nil)
	end)
	local waiting = panel("Waiting", 290, 76, 2)
	waiting.AnchorPoint = Vector2.new(0.5, 0)
	waiting.Position = UDim2.new(0.5, 0, 0, 16)
	local waitingTitle = label(waiting, "", 0, 9, 290, 24, 18, mint, mid)
	local waitingTip = label(waiting, "", 0, 36, 290, 29, 15, white, mid)
	local summary = panel("Results", 350, 308, 4)
	local badge = label(summary, "", 20, 15, 310, 21, 14, amber, mid)
	badge.Name = "Badge"
	local outcome = label(summary, "", 0, 40, 350, 35, 26, mint, mid)
	local report = label(summary, "", 15, 79, 320, 38, 15, white, mid)
	report.TextWrapped = true
	report.TextTruncate = Enum.TextTruncate.None
	local totals: { TextLabel } = {}
	for i, title in { "물에 닿은 횟수", "동료 구조", "단서 촬영" } do
		local cell = box(summary, "Total" .. i, 19 + (i - 1) * 106, 127, 100, 70, steel, 8)
		label(cell, title, 0, 8, 100, 18, 13, muted, mid)
		totals[i] = label(cell, "", 0, 26, 100, 36, 23, mint, mid, Enum.Font.Code)
		totals[i].Name = "Value"
	end
	local stats = label(summary, "", 16, 205, 318, 29, 14, muted, mid)
	local restart = button(summary, "", 19, 244, 312, 46, function()
		send("Restart", nil)
	end)
	local lock = panel("Exit", 300, 366, 6)
	local openKeypad, closeKeypad, retryCode, showTime = lockView(lock, send)
	local layer = box(root, "Camera", 0, 0, 0, 0, navy)
	layer.BackgroundTransparency = 1
	layer.Size = UDim2.fromScale(1, 1)
	layer.ZIndex = 5
	local reveal = viewfinder(layer)
	local banner = panel("Notice", 354, 44, 7)
	local caption = label(banner, "", 10, 0, 334, 44, 15, white, mid)
	caption.TextWrapped = true
	caption.TextTruncate = Enum.TextTruncate.None
	local toastId = 0
	local showingPhoto = false
	local shotId = 0

	-- Keep the controls clear of Roblox's touch joystick and jump button.
	local function resize()
		local width, height = root.AbsoluteSize.X, root.AbsoluteSize.Y
		if width <= 0 or height <= 0 then
			return
		end
		local mobile = Input.TouchEnabled
		local scale = math.clamp(math.min(width / 405, height / 310), 0.65, 1.12)
		local roomy = width >= 755 * scale
		for p, factor in scales do
			factor.Scale =
				math.min(scale, (width - 24) / p.Size.X.Offset, (height - 14) / p.Size.Y.Offset)
		end
		if width >= 790 and not mobile then
			lobby.AnchorPoint = Vector2.new(1, 0.5)
			lobby.Position = UDim2.fromScale(0.955, 0.5)
		else
			lobby.AnchorPoint = center
			lobby.Position = UDim2.fromScale(0.5, 0.5)
		end
		photos.AnchorPoint = if roomy then Vector2.new(0.5, 0) else Vector2.zero
		photos.Position = if roomy then UDim2.new(0.5, 0, 0, 8) else xy(10, 14 + 66 * scale)
		tide.AnchorPoint = if roomy then Vector2.new(1, 0) else Vector2.zero
		tide.Position = if roomy
			then UDim2.new(1, -18 - 110 * scale, 0, 8)
			else xy(10, 14 + 66 * scale)
		cast.AnchorPoint = if mobile then Vector2.new(1, 0.5) else Vector2.new(0.5, 1)
		cast.Position = if mobile then UDim2.new(1, -14, 0.38, 0) else UDim2.new(0.5, 0, 1, -12)
		danger.Position = UDim2.new(0.5, 0, 0, if roomy then 16 + 86 * scale else 22 + 140 * scale)
		if roomy then
			-- The next landing and the relay sign stay clear of the alert.
			danger.Position = xy(10 + 146 * scale, 16 + 84 * scale)
		elseif width >= 654 * scale + 40 then
			-- Second row of a short landscape screen, between the tide meter and throw key.
			danger.Position = UDim2.new(0.5, 34 * scale, 0, 14 + 94 * scale)
		end
		downed.Position = UDim2.fromScale(0.5, 0.56)
		banner.Position = UDim2.new(0.5, 0, 1, -(if mobile then 36 else 96) * scale)
	end
	root:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()

	local api = {}
	local state: any = nil
	function api:toast(text: string)
		toastId += 1
		local id = toastId
		caption.Text = text
		banner.Visible = not showingPhoto
		task.delay(2.25, function()
			if id == toastId then
				banner.Visible = false
			end
		end)
	end
	function api:keypad()
		if state and state.playing and state.phase == "Playing" and not state.down then
			reveal(nil, nil)
			showingPhoto = false
			banner.Visible = false
			showTime(math.ceil(state.time))
			openKeypad(state.digits)
		end
	end
	function api:retryCode()
		retryCode()
	end
	function api:closeKeypad()
		if lock.Visible then
			closeKeypad()
		end
	end
	function api:isKeypadOpen()
		return lock.Visible
	end
	function api:photo(index: number, digit: string)
		if not lock.Visible then
			banner.Visible = false
			shotId += 1
			local shot = shotId
			showingPhoto = true
			reveal(index, digit)
			task.delay(1.35, function()
				if shot == shotId then
					showingPhoto = false
				end
			end)
		end
	end

	function api:update(s: any)
		if state and s.phase ~= state.phase then
			reveal(nil, nil)
			showingPhoto = false
			banner.Visible = false
		end
		state = s
		local result = s.phase == "Won" or s.phase == "Lost"
		local active = s.playing == true and s.phase == "Playing"
		local seconds = math.max(0, math.ceil(s.time))
		if not active or s.down then
			closeKeypad()
		elseif lock.Visible then
			showTime(seconds)
		end
		lobby.Visible = s.playing and s.phase == "Lobby"
		if lobby.Visible then
			drawLobby(s)
		end
		waiting.Visible = not s.playing or s.phase == "Countdown"
		if waiting.Visible then
			waitingTitle.Text = if s.playing
				then string.format("%d초 후 출발", seconds)
				else "다음 탐사 대기 중"
			waitingTip.Text = if s.playing
				then "수로 6곳을 건너 숫자 4개를 촬영하세요."
				elseif s.phase == "Lobby" then "탐사대 정원은 네 명이에요."
				else "이번 탐사가 끝나면 다시 합류해요."
		end
		summary.Visible = result and s.playing
		if summary.Visible then
			local won = s.phase == "Won"
			outcome.Text = if won then "관측소 탈출 성공" else "탐사 중단"
			outcome.TextColor3 = if won then mint else coral
			local _, photosTaken = string.gsub(s.digits, "%d", "")
			totals[1].Text = tostring(s.waterEntries)
			totals[2].Text = tostring(s.rescues)
			totals[3].Text = tostring(photosTaken) .. " / 4"
			badge.Text = if won and s.newBest then "서버 최고 기록" else "탐사대 기록"
			badge.TextColor3 = if won and s.newBest then amber else muted
			report.Text = if not won
				then s.hint
				elseif s.waterEntries == 0 then "전원이 물 한 번 밟지 않고 건넜어요!"
				elseif s.rescues > 0 then "서로를 구하고 함께 탈출했어요."
				else "여섯 수로를 건너 출구를 열었어요."
			stats.Text = (if won then "탈출  " else "경과  ")
				.. clock(s.elapsed)
				.. (if s.best > 0 then "      /      최단  " .. clock(s.best) else "")
			restart.Interactable = s.host
			style(restart, s.host)
			restart.Text = (if s.host then "로비로 돌아가기" else "로비 복귀")
				.. string.format("    %d초", seconds)
		end
		mission.Visible = active and not lock.Visible
		local archive = s.stage == #routeHints + 1
		watch.Visible = active and not lock.Visible
		tide.Visible = active and not archive and not s.down
		checkpoint.Visible = not archive
		for i, bar in routeBars do
			bar.BackgroundColor3 = if i < s.stage then mint elseif i == s.stage then amber else line
		end
		lives.Visible = not archive
		timer.Position = xy(0, if archive then 16 else 4)
		photos.Visible = active and not lock.Visible and archive
		cast.Visible = active and not s.down and not lock.Visible and not archive
		downed.Visible = active and s.down
		danger.Visible = false
		shield.Visible = active and s.protection > 0 and not s.down and not archive
		if shield.Visible then
			shield.Size = xy(98 * math.clamp(s.protection / 3, 0, 1), 3)
		end
		if not active or s.down or lock.Visible then
			guide(nil)
		end
		if not active then
			return
		end
		timer.Text = clock(seconds)
		timer.TextColor3 = if seconds <= 30 then coral else white
		lives.Text = string.format("공동 복귀   %d", s.recoveries)
		lives.TextColor3 = if s.recoveries == 0 then amber else mint
		if shield.Visible then
			lives.Text = string.format("보호 중   %d초", math.ceil(s.protection))
			lives.TextColor3 = mint
		end
		if archive then
			stage.Text = string.format("%02d    /    기록실", #routeHints + 1)
			hint.Text = if string.find(s.digits, "-", 1, true)
				then "주황색 관측기를 찾아 촬영하세요."
				else "01번부터 순서대로 입력하세요."
		else
			local section = math.clamp(s.stage or 1, 1, #routeHints)
			stage.Text = string.format("%02d    /    제%d 수로", section, section)
			checkpoint.Text =
				string.format("중계소   %d / %d", (s.checkpoint or 0), #routeHints - 1)
			checkpoint.TextColor3 = if (s.checkpoint or 0) > 0 then mint else muted
			hint.Text = routeHints[section]
			local wave = tides[s.tide] or tides.Low
			local eta = math.max(0, math.ceil(s.tideTime or 0))
			level.Text = wave.name
			level.TextColor3 = wave.color
			prediction.Text = string.format("%d초 뒤 %s", eta, wave.next)
			prediction.TextColor3 = if s.tide == "Low" and eta <= 3 then amber else white
			for index, bar in meter do
				bar.BackgroundColor3 = if index <= wave.level then wave.color else steel
			end
		end
		for i, digit in snapshots do
			digit.Text = s.digits:sub(i, i)
			digit.TextColor3 = if digit.Text == "-" then line else mint
		end
		style(throw, s.cooldown <= 0)
		throw.Interactable = s.cooldown <= 0
		throw.Text = if s.cooldown > 0
			then string.format("준비 중  %d초", math.ceil(s.cooldown))
			elseif Input.TouchEnabled then "조약돌 던지기"
			else "Q    조약돌 던지기"
		if s.down then
			rescue.Text = string.format("구조 대기    %d초", math.ceil(s.bleed))
			advise.Text = if #s.roster > 1
				then "동료가 다가와 구조하면 횟수를 아껴요."
				elseif s.recoveries > 0 then "시간이 지나면 자동으로 복귀해요."
				else "복귀 횟수를 모두 사용했어요."
			revive.Interactable = s.recoveries > 0
			style(revive, s.recoveries > 0, amber)
			revive.Text = if s.recoveries > 0
				then "혼자 복귀하기    −1"
				else "남은 복귀 횟수 없음"
		elseif not lock.Visible then
			local urgent: any = nil
			for _, member in s.roster do
				if
					member.down
					and member.rescueAt
					and (not urgent or member.remaining < urgent.remaining)
				then
					urgent = member
				end
			end
			local wet = not archive and s.wet
			if wet and not shield.Visible then
				urgent = nil
			end
			guide(urgent)
			if not urgent then
				warning.Text = if wet and shield.Visible
					then "보호가 끝나기 전에 물에서 나오세요."
					elseif
						wet and s.rush
					then "돌진 경보!  원 밖의 발판으로 점프하세요."
					elseif wet then "물소리가 났어요. 발판으로 올라가세요."
					elseif
						s.near and not archive
					then "추격자 접근 중   /   조약돌로 유인하세요."
					else ""
			end
			warning.TextColor3 = if wet and not shield.Visible then coral else amber
			danger.Visible = urgent ~= nil or warning.Text ~= ""
		end
	end
	return api
end

return Interface
