-- The power that attacks spend. The server and the player's own screen both count it with these rules (numbers in Config).
local Config = require(script.Parent.Config)
local Energy = {}

function Energy.new() return { value = Config.MaxPower, spent = -1e6 } end

function Energy.now(e)
	return math.min(Config.MaxPower, e.value + Config.PowerPerSecond * math.max(0, os.clock() - e.spent - Config.PowerDelay))
end

function Energy.spend(e, amount)
	e.value = math.max(0, Energy.now(e) - amount)
	e.spent = os.clock()
end

-- the strongest level of an attack this much power can pay for: 0 (none), 1, 2 or 3
function Energy.best(e, kind)
	local have, best = Energy.now(e), 0
	for tier, cost in Config.Cost[kind] do if have >= cost then best = tier end end
	return best
end

-- what this screen's own player is doing; the bars and the charge indicator read it
Energy.mine = { energy = Energy.new(), power = nil, holding = nil, refused = 0, need = 0 }

return Energy