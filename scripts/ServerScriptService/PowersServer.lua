-- Checks what each player asks to do, tells everyone else to show it, deals the damage, heals, and runs the support moves.
local Players = game:GetService("Players")
local Powers = game:GetService("ReplicatedStorage"):WaitForChild("Powers")
local Config = require(Powers.Config)
local Flight = require(Powers.Flight)
local Energy = require(Powers.Energy)
local Action = Powers.Action

local states = {} -- [player] = { power, energy, busy, holdAt, actAt, buff, buffEnds, restUntil, hurtAt, combo = { step, chain, ends } }

local function human(player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return hum, char, root end
	return nil
end

local function stats(player)
	local s = states[player]
	return Config.now(s and s.power, s and s.buff)
end

-- the health bar changes size with the power; how full it is stays the same, so changing power never heals
local function fitHealth(player)
	local hum = human(player)
	if not hum then return end
	local full = Config.now(states[player].power).Health
	if hum.MaxHealth == full then return end
	local k = hum.Health / hum.MaxHealth
	if full > hum.MaxHealth then hum.MaxHealth = full hum.Health = full * k else hum.Health = full * k hum.MaxHealth = full end
end

local function endBuff(player)
	local s = states[player]
	if not (s and s.buff) then return end
	s.buff = nil
	if player.Character then player.Character:SetAttribute("Buff", nil) end
	Action:FireAllClients("buff", player.Character, "", 0)
end

local function reset(player)
	local old = states[player]
	-- the rest time of the support move carries over, so dying is no way around it
	states[player] = { busy = 0, energy = Energy.new(), restUntil = old and old.restUntil or 0, ultimateUntil = old and old.ultimateUntil or 0, hurtAt = 0 }
	Action:FireClient(player, "energy", Config.MaxPower)
end

local function others(player, ...)
	for _, p in Players:GetPlayers() do
		if p ~= player then Action:FireClient(p, ...) end
	end
end

-- defeated by a power: the body stays whole and still while every screen plays that season's ending
local function defeat(model, root, power)
	if model:GetAttribute("Defeated") then return end
	model:SetAttribute("Defeated", true)
	local owner = Players:GetPlayerFromCharacter(model)
	local own = owner and states[owner] and states[owner].power -- a player with a power on falls in their own way
	if own then -- on the ground, even if it happened in the air
		local hum, down = model:FindFirstChildOfClass("Humanoid"), RaycastParams.new()
		down.FilterType, down.FilterDescendantsInstances = Enum.RaycastFilterType.Exclude, { model }
		local floor = workspace:Raycast(root.Position, Vector3.new(0, -80, 0), down)
		if floor and hum then root.CFrame = CFrame.new(floor.Position + Vector3.new(0, hum.HipHeight + root.Size.Y / 2, 0)) * root.CFrame.Rotation end
	end
	root.Anchored = true
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then p.CanCollide, p.CanTouch, p.CanQuery = false, false, false end
	end
	-- Roblox switches the joints of newer avatars off at death, and the body would drop out of the world: they stay on
	local joints = {}
	for _, j in model:GetDescendants() do if j:IsA("AnimationConstraint") then table.insert(joints, j) end end
	if #joints > 0 then
		for _, j in joints do
			j.Enabled = true
			j:GetPropertyChangedSignal("Enabled"):Connect(function() if not j.Enabled then j.Enabled = true end end)
		end
	end
	Action:FireAllClients(own and "fell" or "death", model, own or power)
end

local function hurt(player, char, humanoids, damage, push, from, power, tier)
	local mine = stats(player)
	local struck, dealt = {}, 0
	for hum in humanoids do
		local root = hum.Parent and hum.Parent:FindFirstChild("HumanoidRootPart")
		if hum.Health <= 0 or not root then continue end
		local owner = Players:GetPlayerFromCharacter(hum.Parent)
		local amount = damage * mine.Damage
		if owner and states[owner] then
			amount *= 1 - stats(owner).Defense
			states[owner].hurtAt = os.clock()
		end
		local before, breaks = hum.Health, hum.BreakJointsOnDeath
		if amount >= before then hum.BreakJointsOnDeath = false end -- or the body would fall to pieces before its animation
		hum:TakeDamage(amount)
		dealt += before - math.max(0, hum.Health)
		table.insert(struck, hum.Parent)
		if hum.Health <= 0 then
			defeat(hum.Parent, root, power)
			Action:FireClient(player, "won")
			continue
		end
		hum.BreakJointsOnDeath = breaks
		if push > 0 then
			local away = root.Position - from
			away = Vector3.new(away.X, 0, away.Z)
			local v = (away.Magnitude > 0.1 and away.Unit or Vector3.xAxis) * push + Vector3.new(0, push * 0.55, 0)
			if owner then Action:FireClient(owner, "knock", v) elseif not root.Anchored then root.AssemblyLinearVelocity = v end
		end
	end
	if dealt > 0 and mine.Drain > 0 then
		local hum = human(player)
		if hum then hum.Health = math.min(hum.MaxHealth, hum.Health + dealt * mine.Drain) end
	end
	if #struck > 0 then
		for _, p in Players:GetPlayers() do Action:FireClient(p, "hit", char, power, tier, struck, p == player) end
	end
end

local function gather(char, parts, found)
	found = found or {}
	for _, part in parts do
		local model = part:FindFirstAncestorOfClass("Model")
		local hum = model and model ~= char and model:FindFirstChildOfClass("Humanoid")
		if hum then found[hum] = true end
	end
	return found
end

local function ball(char, at, radius) return gather(char, workspace:GetPartBoundsInRadius(at, radius)) end

-- one hit of the melee combo
local function strike(player, char, root, power, step, dir, rate)
	local s = Config.Combo[power][step]
	task.wait(s.hit / rate)
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not (root.Parent and hum and hum.Health > 0) then return end
	local look = Vector3.new(dir.X, 0, dir.Z).Unit
	-- looked at twice: where they are, and a moment later where the step forward took them (it reaches the server a little late)
	local before = ball(char, root.Position + look * s.ahead, s.wide)
	hurt(player, char, before, Config.Damage.Melee, s.push, root.Position - look * 3, power, s.weight)
	task.wait(0.07)
	if not (root.Parent and hum.Health > 0) then return end
	local more = ball(char, root.Position + look * s.ahead, s.wide)
	for h in before do more[h] = nil end
	if next(more) then hurt(player, char, more, Config.Damage.Melee, s.push, root.Position - look * 3, power, s.weight) end
end

local function shoot(player, char, root, power, tier, dir, rate, throw)
	local timing = Config.timing(power, "Range", tier, rate)
	local damage, push = Config.Damage.Range[tier], Config.Knockback[tier]
	local hurt = function(p, ch, found, dmg, force, from) hurt(p, ch, found, dmg, force, from, power, tier) end
	local function alive() return root.Parent and char:FindFirstChildOfClass("Humanoid") and char:FindFirstChildOfClass("Humanoid").Health > 0 end
	task.wait(timing.hit)
	if not alive() then return end
	local here = root.Position
	local look = Vector3.new(dir.X, 0, dir.Z).Unit

	if tier < 3 then
		local from = here + Vector3.new(0, 0.5, 0)
		local stop = Flight.path(from, dir, Config.Range[tier], Config.Width[tier], { char })
		task.wait(math.max(0.04, ((stop - from).Magnitude - 2) / (Config.Speed[tier] * throw)))
		hurt(player, char, ball(char, stop, Config.Blast[tier]), damage, push, stop - dir * 2)
	elseif timing.cone then -- the tiger's roar: the ground heaves in a widening wedge, over and over
		local ticks = 8
		for i = 1, ticks do
			if not alive() then return end
			local found = {}
			for part = 1, 6 do
				local far = Config.Range[3] * (part - 0.4) / 6
				for h in ball(char, here + look * far, 5 + part * 1.6) do found[h] = true end
			end
			hurt(player, char, found, damage / ticks, i == ticks and push or 0, here)
			task.wait((timing.stop - timing.hit) / ticks)
		end
	else -- the phoenix, the tidal wave and the dragon: something huge crossing the ground
		local done = {}
		local steps = 14
		for i = 0, steps do
			local far = 5 + (Config.Range[3] - 5) * i / steps
			local found = ball(char, here + look * far + Vector3.new(0, 2, 0), i == steps and 16 or 10)
			for h in found do if done[h] then found[h] = nil else done[h] = true end end
			hurt(player, char, found, damage, push, here)
			task.wait((timing.stop - timing.hit) / steps)
		end
	end
end

-- the support move takes effect: one at a time, never on top of itself
local function support(player, char, power)
	task.wait(Config.Support[power].At)
	local s, hum = states[player], human(player)
	if not (s and hum) or player.Character ~= char or s.power ~= power then return end
	local move = Config.Support[power]
	s.buff, s.buffEnds = power, os.clock() + move.Time
	char:SetAttribute("Buff", power)
	Action:FireAllClients("buff", char, power, move.Time)
	if move.Now then
		hum.Health = math.min(hum.MaxHealth, hum.Health + move.Now)
		for _, friend in Players:GetPlayers() do
			if friend ~= player and not player.Neutral and friend.Team == player.Team then
				local h, _, r = human(friend)
				if h and (r.Position - hum.RootPart.Position).Magnitude < (move.Team or 0) then h.Health = math.min(h.MaxHealth, h.Health + move.Now) end
			end
		end
	end
end

-- the ultimate move: every hit looks again at who is standing there
local function ultimate(player, char, root, power, look, far)
	local move = Config.Ultimate[power]
	local center = root.Position + look * far
	local t = 0
	for i, when in move.Hits do
		task.wait(when - t)
		t = when
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not (root.Parent and hum and hum.Health > 0) then return end
		hurt(player, char, ball(char, center, move.Radius), move.Damage / #move.Hits, i == #move.Hits and move.Push or 0, far > 0 and center - look * 3 or root.Position, power, i == #move.Hits and 3 or 2)
	end
end

local function direction(v)
	return typeof(v) == "Vector3" and v == v and math.abs(v.Magnitude - 1) < 0.05 and Vector3.new(v.X, 0, v.Z).Magnitude > 0.1
end

-- takes the power for something, if there is enough (3 is room for lag)
local function pay(player, s, cost)
	if Energy.now(s.energy) + 3 < cost then
		Action:FireClient(player, "energy", Energy.now(s.energy))
		return false
	end
	Energy.spend(s.energy, cost)
	Action:FireClient(player, "energy", s.energy.value)
	return true
end

Action.OnServerEvent:Connect(function(player, what, a, b, c)
	local s = states[player]
	local hum, char, root = human(player)
	if not (s and hum) then return end
	local now = os.clock()
	if what == "power" then
		if now < s.busy or s.holdAt then return end
		if a ~= "" and not (typeof(a) == "string" and Config.Charge[a]) then return end
		endBuff(player)
		if a == "" then
			s.power = nil
		else
			s.power = a
			s.busy = now + Config.Charge[a] - 0.4
		end
		s.combo = nil
		char:SetAttribute("Power", a)
		hum.BreakJointsOnDeath = a == "" -- with a power on, the body stays whole for its own ending
		fitHealth(player)
		others(player, "power", char, a)
	elseif what == "hold" then
		if not s.power or now < s.busy then return end
		s.holdAt = now
		others(player, "hold", char)
	elseif what == "melee" then -- a: which hit of the combo, b: where to
		if not s.power or s.holdAt or not direction(b) then return end
		local k, list = s.combo, Config.Combo[s.power]
		if k and now < k.chain - 0.12 or not k and now < s.busy then return end
		local step = k and now < k.ends + 0.3 and k.step % #list + 1 or 1 -- the server keeps its own count
		if a == 1 then step = 1 end
		if not pay(player, s, Config.Cost.Melee) then return end
		local rate, hit = stats(player).Attack, list[step]
		s.combo = { step = step, chain = now + hit.chain / rate, ends = now + hit.length / rate + Config.ComboKeep }
		s.busy = s.combo.chain - 0.2
		others(player, "melee", char, step, b.Unit, rate)
		task.spawn(strike, player, char, root, s.power, step, b.Unit, rate)
	elseif what == "tier" then
		if s.holdAt and (a == 2 or a == 3) then others(player, "tier", char, a) end
	elseif what == "attack" then
		if not (s.power and s.holdAt and direction(b)) then return end
		if a ~= 1 and a ~= 2 and a ~= 3 then return end
		local held = now - s.holdAt + 0.25 -- a little room for lag
		local tier = math.min(a, held >= Config.HeavyAt and 3 or held >= Config.MediumAt and 2 or 1)
		s.holdAt = nil
		if not pay(player, s, Config.Cost.Range[tier]) then
			others(player, "cancel", char)
			return
		end
		local st = stats(player)
		s.combo = nil
		s.busy = now + Config.timing(s.power, "Range", tier, st.Attack).length * 0.86 - 0.25
		others(player, "attack", char, tier, b.Unit, st.Attack, st.Throw)
		task.spawn(shoot, player, char, root, s.power, tier, b.Unit, st.Attack, st.Throw)
	elseif what == "support" then
		if not s.power or now < s.busy or s.holdAt then return end
		if now < s.restUntil - 0.3 then -- still resting: tell the player's screen the real time left
			Action:FireClient(player, "rest", s.restUntil - now)
			return
		end
		if not pay(player, s, Config.Support[s.power].Cost) then return Action:FireClient(player, "rest", 0) end
		s.combo = nil
		s.restUntil = now + Config.Support[s.power].Rest
		s.busy = now + Config.Support[s.power].Length - 0.25
		Action:FireClient(player, "rest", Config.Support[s.power].Rest)
		others(player, "support", char)
		task.spawn(support, player, char, s.power)
	elseif what == "ultimate" then -- a: where to, b: how far
		if not s.power or now < s.busy or s.holdAt or not direction(a) or typeof(b) ~= "number" or b ~= b then return end
		if now < s.ultimateUntil - 0.3 then return Action:FireClient(player, "ultimaterest", s.ultimateUntil - now) end
		local move = Config.Ultimate[s.power]
		if not pay(player, s, move.Cost) then return Action:FireClient(player, "ultimaterest", 0) end
		s.combo = nil
		s.ultimateUntil = now + move.Rest
		s.busy = now + move.Length - 0.25
		local look = Vector3.new(a.X, 0, a.Z).Unit
		local far = math.clamp(b, 0, math.max(move.Ahead, move.Reach))
		others(player, "ultimate", char, look, far)
		task.spawn(ultimate, player, char, root, s.power, look, far)
	elseif what == "act" then -- a somersault or a dash, only for show
		if (a ~= "Flip" and a ~= "Dash" and not (a == "Victory" and s.power)) or now - (s.actAt or 0) < 0.25 then return end
		s.actAt = now
		others(player, "act", char, a)
	end
end)

-- health coming back, and support moves running out
task.spawn(function()
	while true do
		local dt = task.wait(0.25)
		for player, s in states do
			if s.buff and os.clock() > s.buffEnds then endBuff(player) end
			local hum = human(player)
			if hum then
				local base = Config.now(s.power).Heal
				local extra = stats(player).Heal - base -- the support move's healing doesn't stop when hit
				local amount = (os.clock() - s.hurtAt > Config.HealDelay and base or 0) + extra
				if hum.Health < hum.MaxHealth then hum.Health = math.min(hum.MaxHealth, hum.Health + amount * dt) end
			end
		end
	end
end)

local function spawned(player, char)
	reset(player)
	local hum = char:WaitForChild("Humanoid", 10)
	if hum then
		hum.Died:Connect(function() -- any other way of dying with a power on: a fall, a trap, the reset button
			local s, root = states[player], char:FindFirstChild("HumanoidRootPart")
			if s and s.power and root and player.Character == char then defeat(char, root, s.power) end
		end)
	end
	-- Roblox's own healing script is replaced by the rule above
	local old = char:WaitForChild("Health", 5)
	if old and old:IsA("Script") then old:Destroy() end
end
local function join(player)
	reset(player)
	player.CharacterAdded:Connect(function(char) spawned(player, char) end)
	if player.Character then task.spawn(spawned, player, player.Character) end
end
Players.PlayerAdded:Connect(join)
for _, p in Players:GetPlayers() do join(p) end
Players.PlayerRemoving:Connect(function(p) states[p] = nil end)
