--!strict
-- This module owns the party and the secret. Only revealed slots leave the server.
local Round = {}
Round.__index = Round

type Mode = { count: number, speed: number, seconds: number, lives: number, delay: number }
local modes: { [string]: Mode } = {
	Easy = { count = 1, speed = 14, seconds = 360, lives = 5, delay = 1.7 },
	Normal = { count = 2, speed = 17, seconds = 300, lives = 3, delay = 1.1 },
	Hard = { count = 3, speed = 21, seconds = 240, lives = 1, delay = 0.75 },
}

type Member = { ready: boolean, downUntil: number, nextThrow: number, shield: number }
type State = {
	phase: string,
	mode: string,
	order: { number },
	members: { [number]: Member },
	started: number,
	deadline: number,
	elapsed: number,
	reason: string,
	recoveries: number,
	waterEntries: number,
	rescues: number,
	newBest: boolean,
	checkpoint: number,
	digits: { string },
	secret: string,
	best: { [string]: number },
	generation: number,
}
export type Session = typeof(setmetatable({} :: State, Round))
local random = Random.new()

function Round.new(): Session
	local state: State = {
		phase = "Lobby",
		mode = "Easy",
		order = {},
		members = {},
		started = 0,
		deadline = 0,
		elapsed = 0,
		reason = "",
		recoveries = modes.Easy.lives,
		waterEntries = 0,
		rescues = 0,
		newBest = false,
		checkpoint = 0,
		digits = { "-", "-", "-", "-" },
		secret = "",
		best = {},
		generation = 0,
	}
	return setmetatable(state, Round)
end

function Round.settings(self: Session): Mode
	return modes[self.mode]
end

function Round.join(self: Session, id: number): boolean
	if self.phase ~= "Lobby" or #self.order >= 4 or self.members[id] then
		return false
	end
	table.insert(self.order, id)
	self.members[id] = { ready = #self.order == 1, downUntil = 0, nextThrow = 0, shield = 0 }
	return true
end

function Round.reset(self: Session)
	self.phase = "Lobby"
	self.reason, self.secret = "", ""
	self.started, self.elapsed, self.deadline = 0, 0, 0
	self.recoveries = self:settings().lives
	self.checkpoint = 0
	self.waterEntries, self.rescues, self.newBest = 0, 0, false
	self.generation += 1
	table.clear(self.members)
	table.clear(self.order)
	self.digits = { "-", "-", "-", "-" }
end

function Round.leave(self: Session, id: number)
	local slot = table.find(self.order, id)
	if not slot then
		return
	end
	self.members[id] = nil
	table.remove(self.order, slot)
	if #self.order == 0 then
		self:reset()
	else
		self.members[self.order[1]].ready = true
	end
end

function Round.canStart(self: Session): boolean
	if self.phase ~= "Lobby" or #self.order == 0 then
		return false
	end
	for _, id in self.order do
		if not self.members[id].ready then
			return false
		end
	end
	return true
end

function Round.lobby(
	self: Session,
	id: number,
	action: string,
	value: string?,
	now: number
): boolean
	if self.phase ~= "Lobby" or not self.members[id] then
		return false
	end
	if id ~= self.order[1] then
		if action ~= "Ready" then
			return false
		end
		self.members[id].ready = not self.members[id].ready
	elseif action == "Vote" and value and modes[value] then
		if value ~= self.mode then
			self.mode = value
			self.recoveries = modes[value].lives
			for index, uid in self.order do
				self.members[uid].ready = index == 1
			end
		end
	elseif action == "Start" and self:canStart() then
		self.phase, self.deadline = "Countdown", now + 3
	else
		return false
	end
	return true
end

function Round.finish(self: Session, now: number, won: boolean, reason: string)
	if self.phase ~= "Playing" then
		return
	end
	self.elapsed = math.max(0, now - self.started)
	self.phase = if won then "Won" else "Lost"
	self.reason = reason
	self.deadline = now + 10
	if won then
		self.newBest = self.elapsed < (self.best[self.mode] or math.huge)
		if self.newBest then
			self.best[self.mode] = self.elapsed
		end
	end
end

function Round.active(self: Session, id: number, now: number): boolean
	local member = self.members[id]
	return self.phase == "Playing"
		and now < self.deadline
		and member ~= nil
		and member.downUntil == 0
end

function Round.capture(self: Session, id: number, now: number): boolean
	if not self:active(id, now) or self.members[id].shield > now then
		return false
	end
	self.members[id].downUntil = now + 15
	return true
end

-- A teammate may get someone up for free. Only a self-recovery spends a buoy.
function Round.rescue(self: Session, id: number, rescuer: number, now: number): boolean
	local member = self.members[id]
	if self.phase ~= "Playing" or not member or member.downUntil == 0 or now >= self.deadline then
		return false
	end
	if id == rescuer then
		if self.recoveries <= 0 then
			return false
		end
		self.recoveries -= 1
	elseif not self:active(rescuer, now) or now >= member.downUntil then
		return false
	else
		self.rescues += 1
	end
	member.downUntil = 0
	member.shield = now + 3
	return true
end

function Round.shoot(self: Session, id: number, index: number, now: number): string?
	if not self:active(id, now) or not self.digits[index] then
		return nil
	end
	self.digits[index] = string.sub(self.secret, index, index)
	return self.digits[index]
end

function Round.unlock(self: Session, id: number, value: string, now: number): boolean
	if not self:active(id, now) or table.find(self.digits, "-") or self.secret ~= value then
		return false
	end
	self:finish(now, true, "")
	return true
end

function Round.tick(self: Session, now: number): { number }
	local returned = {}
	if self.phase == "Countdown" and now >= self.deadline then
		self.phase, self.started = "Playing", now
		self.deadline = now + self:settings().seconds
		self.secret = string.format("%04d", random:NextInteger(0, 9999))
	elseif self.phase == "Playing" then
		self.elapsed = now - self.started
		if now >= self.deadline then
			self:finish(
				now,
				false,
				"관측소가 침수됐어요. 제한 시간이 끝났습니다."
			)
			return returned
		end
		local allDown = true
		for _, id in self.order do
			local untilTime = self.members[id].downUntil
			if untilTime == 0 then
				allDown = false
			elseif untilTime <= now then
				if not self:rescue(id, id, now) then
					self:finish(
						now,
						false,
						"구조 시간이 지났어요. 남은 구조 부표가 없습니다."
					)
					return returned
				end
				allDown = false
				table.insert(returned, id)
			end
		end
		if allDown and self.recoveries == 0 then
			self:finish(now, false, "모두 붙잡혔어요. 함께 다시 도전해 보세요.")
		end
	elseif (self.phase == "Lost" or self.phase == "Won") and now >= self.deadline then
		self:reset()
	end
	return returned
end

return Round
