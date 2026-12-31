--!strict
-- Server-only suite. Every clock value is injected, so no task.wait or client
-- timing is required. Keep the production generator, then pin the puzzle input.
local Round =
	require(game:GetService("ServerScriptService"):WaitForChild("Server"):WaitForChild("Round"))

local function start(round: Round.Session, count: number, mode: string, now: number)
	for id = 1, count do
		assert(round:join(id), "join party")
	end
	assert(round:lobby(1, "Vote", mode, now), "select mode")
	for id = 2, count do
		assert(round:lobby(id, "Ready", nil, now), "member ready")
	end
	assert(round:canStart() and round:lobby(1, "Start", nil, now), "host starts countdown")
	assert(not round:join(55) and not round:lobby(1, "Vote", "Hard", now), "lock countdown")
	round:tick(now + 2.99)
	assert(
		round.phase == "Countdown" and not round:active(1, now + 2.99),
		"keep countdown for three seconds"
	)
	round:tick(now + 3)
	assert(round:active(1, now + 3) and not round:join(99), "reject late join")
	assert(string.match(round.secret, "^%d%d%d%d$"), "generate four digits")
	round.secret = "0482"
end

local function lobby()
	local r = Round.new()
	assert(not r:canStart() and not r:lobby(99, "Start", nil, 0), "reject empty start")
	assert(r:join(1) and not r:join(1), "reject duplicate member")
	assert(not r:lobby(1, "Vote", "Unknown", 0), "reject invalid mode")
	assert(not r:lobby(1, "Ready", nil, 0), "host stays ready")
	assert(r:join(2) and r:join(3) and r:join(4) and not r:join(5), "enforce four-player cap")
	assert(not r:lobby(2, "Vote", "Normal", 0), "only host sets mode")
	assert(not r:lobby(1, "Start", nil, 0), "wait for guests")
	for id = 2, 4 do
		assert(r:lobby(id, "Ready", nil, 0), "ready guest")
	end
	assert(r:canStart() and not r:lobby(2, "Start", nil, 0), "reject guest start")
	assert(r:lobby(1, "Vote", "Normal", 0) and not r:canStart(), "switch mode")
	for id = 2, 4 do
		assert(not r.members[id].ready, "clear previous votes")
	end
	r:leave(1)
	assert(r.order[1] == 2 and r.members[2].ready and not r.members[1], "reassign host")
	for id = 3, 4 do
		assert(r:lobby(id, "Ready", nil, 1), "ready after host left")
	end
	assert(r:lobby(2, "Start", nil, 1), "new host starts")
	for id = 2, 4 do
		r:leave(id)
	end
	r:tick(5)
	assert(r.phase == "Lobby" and #r.order == 0 and not r:canStart(), "cancel empty countdown")
end

local function rescue()
	local r = Round.new()
	start(r, 2, "Hard", 0)
	assert(not r:capture(99, 4), "reject nonmember capture")
	assert(r:capture(1, 4) and not r:capture(1, 5), "prevent repeat capture")
	assert(not r:active(1, 5) and not r:shoot(1, 1, 5), "block camera while down")
	assert(not r:rescue(1, 99, 5), "reject nonmember rescue")
	assert(r:rescue(1, 2, 6) and not r:rescue(1, 2, 6), "reject repeated rescue")
	assert(
		r.rescues == 1 and r.recoveries == 1 and not r:capture(1, 8.99),
		"free rescue and immunity"
	)
	assert(r:capture(1, 9) and r:rescue(1, 1, 10), "spend last buoy")
	assert(r.rescues == 1, "self recovery does not count as a team rescue")
	assert(r:capture(2, 11) and not r:rescue(2, 2, 11), "no buoy left")
	assert(r:rescue(2, 1, 12), "allow teammate rescue for free") -- Free rescue even with an empty buoy rack.
	assert(r:capture(1, 16) and r:capture(2, 16), "capture both")
	assert(not r:rescue(1, 2, 16), "block downed helper")
	r:tick(16)
	assert(r.phase == "Lost" and r.best.Hard == nil and r.reason ~= "", "all down with no buoys")
	r.waterEntries = 3
	r:tick(26)
	assert(r.waterEntries == 0 and r.rescues == 0, "clear team counts on reset")
	assert(r:join(3) and r.recoveries == 1 and r.secret == "", "reopen clean lobby")
end

local function solo()
	local r = Round.new()
	start(r, 1, "Hard", 0)
	assert(r:capture(1, 5), "solo capture")
	assert(#r:tick(19.99) == 0 and not r:active(1, 19.99), "wait for automatic recovery")
	local revived = r:tick(20)
	assert(#revived == 1 and revived[1] == 1 and r:active(1, 20), "return exactly one player")
	assert(r.recoveries == 0 and #r:tick(21) == 0, "charge exactly one buoy")
	local timeout = r.deadline
	assert(not r:active(1, timeout) and not r:shoot(1, 1, timeout), "reject actions at deadline")
	r:tick(timeout)
	assert(r.phase == "Lost" and r.reason ~= "" and r.best.Hard == nil, "timeout awards no record")
end

local function photographs()
	local r = Round.new()
	start(r, 2, "Normal", 0)
	assert(
		not r:shoot(1, 0, 4) and not r:shoot(2, 5, 4) and not r:shoot(99, 1, 4),
		"reject invalid shots"
	)
	assert(r:shoot(2, 3, 4) == "8" and r:shoot(1, 1, 5) == "0", "accept nonsequential photos")
	assert(r:shoot(2, 3, 6) == "8" and r:shoot(2, 4, 7) == "2", "ignore duplicate progress")
	assert(
		table.concat(r.digits) == "0-82" and not r:unlock(1, "0482", 8),
		"reject known code before all photos"
	)
	assert(r:shoot(1, 2, 9) == "4" and table.concat(r.digits) == "0482", "share ordered slots")
	assert(
		not r:unlock(1, "482", 10) and not r:unlock(2, "0483", 10),
		"reject truncated or incorrect code"
	)
	assert(r:capture(1, 11) and not r:unlock(1, "0482", 11), "block downed keypad")
	assert(r:unlock(2, "0482", 23) and not r:unlock(2, "0482", 24), "award one win")
	assert(
		r.phase == "Won" and r.elapsed == 20 and r.best.Normal == 20 and r.newBest,
		"save elapsed time"
	)
	r:tick(33)
	assert(
		table.concat(r.digits) == "----" and r.secret == "" and #r.order == 0,
		"clear photos and roster"
	)
	start(r, 1, "Normal", 34)
	r:finish(65, true, "")
	assert(r.best.Normal == 20 and not r.newBest, "retain faster result")
	r:tick(75)
	start(r, 4, "Normal", 76)
	r:finish(91, true, "")
	assert(
		r.newBest and r.best.Normal == 12 and r.best.Easy == nil and Round.new().best.Normal == nil,
		"improve record only for current session and mode"
	)
end

local function run()
	lobby()
	rescue()
	solo()
	photographs()
	print("[Round.spec] PASS lobby, rescue, solo, photographs, records")
end

return run
