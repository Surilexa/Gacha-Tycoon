-- The time inside an arena. It runs slower than real time when the players there picked a slower game speed, so everything
-- in a fight that is timed by it slows down together: attacks, abilities, how long they last, and the boss timer.
local Clock = {}

function Clock.new()
	return { time = os.clock(), at = os.clock(), pace = 1 }
end

-- The seconds that have passed on it.
function Clock.now(clock)
	return clock.time + (os.clock() - clock.at) * clock.pace
end

-- pace is how fast it runs from now on: 1 is real time.
function Clock.setPace(clock, pace)
	clock.time, clock.at, clock.pace = Clock.now(clock), os.clock(), pace
end

return Clock
