-- Picks the right season for every move. The looks live in Summer, Fall, Winter and Spring; shared pieces live in Kit.
local Config = require(script.Parent.Config)
local Poser = require(script.Parent.Poser)
local Fx = require(script.Parent.Fx)
local Beasts = require(script.Parent.Beasts)
local Aura = require(script.Parent.Aura)
local K = require(script.Parent.Kit)
local Support = require(script.Parent.Support)
local Legend = require(script.Parent.Legend)
local Sounds = require(script.Parent.Sounds)
local CF, ANG, V = CFrame.new, CFrame.Angles, Vector3.new
local TIERS = { "light", "medium", "heavy" }

local SEASONS = {}
for _, name in Config.Seasons do SEASONS[name] = require(script.Parent[name]) end

local Moves = {}

function Moves.aura(c)
	local a = Aura.start(c.char, c.power)
	return a.stop, a
end

-- the transformation. Still, then the light gathers from the ground up, holds its breath, and bursts into a pillar of light;
-- the guardian appears behind the player. Returns the aura it lights
function Moves.charge(c)
	local C = Config.Colors[c.power]
	local marks = Poser.info(c.power .. "Charge").marks
	local a = Aura.start(c.char, c.power)
	a.level = 0
	local floor = Fx.floor(c.root.Position, c.char)
	local span = marks.burst - marks.gather
	local Flow = K.Flow
	K.at(c, marks.gather, function()
		Sounds.season(c.power, "gather", c.root.Position, 1.2)
		Flow.rings(floor, 9, C, span + 0.5, { hold = 9, into = 0.9 })
		task.delay(span * 0.4, Flow.rings, floor, 14, C, span * 0.8, { hold = 6, into = 0.7, spin = -0.3 })
		Flow.blaze(floor, 4.4, 6.5, C, span, { grow = 0.25 })
		Flow.pillar(floor, 3, 22, C, span + 0.1, { seen = 0.3 })
		for i = 0, 1 do task.delay(span * i * 0.42, Flow.swirl, floor, c.power == "Fall" and 3 or 5.4, 6 + i * 2.5, C, span * 0.55, { close = true, spin = 4 + i }) end
		local chest = Fx.point(c.root)
		K.pull(chest, C, span - 0.12)
		local light = Fx.light(chest, C.light, 10, 0)
		Fx.run(span, function(u) light.Range, light.Brightness = 10 + 16 * u, 2.4 * u end, function() light:Destroy() end)
		task.delay(span + 2, chest.Destroy, chest)
		Fx.run(span, function(u) a.level = 0.2 + 1.1 * u * u end)
		local Myth = K.Myth
		Myth.behind(c.power, c.root, 13, span + 0.12, { high = 2.6, into = 0.7, leave = 0.14 })
		Myth.talismans(c.power, floor + V(0, 3, 0), C, span + 0.05, 8, { far = 5.4, high = 3 })
		Myth.clouds(floor, 9, C, span + 0.9, 6)
		Myth.stones(floor, 7, C, span + 0.25, c.power == "Fall" and 14 or 8)
		if c.power == "Winter" then Myth.lotus(floor, 5.4, C, span + 1.6, { into = 1 }) end
		for i = 0, 3 do task.delay(span * i / 4, Myth.embers, floor, 6, C, 10) end
	end)
	SEASONS[c.power].charge(c, C, marks, a, floor)
	K.at(c, marks.burst - 0.1, function() K.glint(c.root.Position, 8, C, 0.16) end)
	K.at(c, marks.burst, function()
		Sounds.season(c.power, "burst", c.root.Position, 1.6)
		K.flash(floor + V(0, 1, 0), 9, C, 0.16)
		Flow.hit(floor + V(0, 0.5, 0), 15, C, 0.5, true)
		Flow.pillar(floor, 5, 60, C, 0.9, { seen = 0.6 }) -- gone before the guardian is fully up
		Flow.rings(floor, 26, C, 1.5, { into = 0.7, hold = 1.6 })
		Flow.rings(floor, 11, C, 2.2, { into = 0.3, hold = 4 })
		-- low and wide, so the player stands clear above it
		if c.power == "Summer" then Flow.leap(floor, 11, 6, C, 1.1) else Flow.leap(floor, 11, 5.5, C, 1.7, { kind = "shards" }) end
		Flow.blaze(floor, 6, 3.2, C, 1.3, { every = 0.3 })
		Flow.swirl(floor, 11, 5, C, 1.3, { spin = 4 })
		K.clouds(floor, 14, 4.6, 24, C, 1.6)
		K.sparks(CF(floor + V(0, 1, 0)), 46, 62, C, { spread = Vector2.new(70, 180) })
		Fx.light(floor + V(0, 5, 0), C.light, 46, 5, 1.1)
		K.Myth.clouds(floor, 17, C, 2.3, 8, { high = 0.6 })
		K.Myth.embers(floor, 12, C, 34)
		Fx.shake(floor, 2)
		if c.mine then Fx.punch(9) end
		Fx.run(1.4, function(u) a.level = Fx.lerp(2.4, 1, Fx.out(u, 2)) end)
	end)
	return a.stop, a
end

-- ================================================================ holding an attack button
-- The aura swells and the guardian's spirit appears behind the player, bigger with every tier.
-- returns { tier = function(n), stop = function(after) }
function Moves.hold(c, aura)
	local C = Config.Colors[c.power]
	local season = SEASONS[c.power]
	local chest = Fx.point(c.root)
	local level, goal = 0, 1
	local stopPull = K.pull(chest, C, nil, 0.55)
	local light = Fx.light(chest, C.light, 8, 0.6)
	local spirit, seen = nil, 1
	local ending = false
	local stopRun = Fx.run(math.huge, function(_, t, dt)
		level += (goal - level) * math.min(1, dt * 9)
		if aura then aura.level = 1 + level * 0.32 + math.sin(t * 22) * 0.05 * level end
		light.Range, light.Brightness = 7 + level * 4, 0.4 + level * 0.5
		if spirit then
			seen += ((ending and 1 or goal == 3 and 0.25 or 0.5) - seen) * math.min(1, dt * (ending and 14 or 8))
			spirit.fade(seen)
			season.spirit(spirit, c, t, level)
		end
	end, function()
		if spirit then spirit.free() end
		light:Destroy()
		if aura then aura.level = c.char:GetAttribute("Buff") and 1.35 or 1 end
	end)
	local api = {}
	Sounds.season(c.power, "hold", c.root.Position, 1)
	function api.tier(n)
		goal = n
		Sounds.season(c.power, "tier", c.root.Position, n - 1)
		if c.mine then Sounds.mine("charged") end
		local p = c.root.Position
		local floor = Fx.floor(p, c.char)
		if not spirit then
			spirit = c.power == "Spring" and Beasts.dragon(24) or Beasts.spawn(Config.Beast[c.power])
			spirit.glow(c.power == "Fall" and 0.7 or 0.3)
			spirit.fade(1)
		end
		K.seal(floor, 3 + n * 2.2, C, 0.9, { spin = 0.8 })
		K.glint(p + Vector3.new(0, 1, 0), 2.5 + n * 1.2, C, 0.2)
		K.halo(p, 6 + n * 4, C, 0.3)
		K.sparks(p, 8 + n * 8, 18 + n * 9, C)
		K.sweep(floor, 8 + n * 6, C, 0.4, 1)
		if c.mine then Fx.lean((n - 1) * 3) end
		if n == 3 then
			Fx.shake(p, 1.2)
			spirit.glow(0.45)
			K.burst("spikes", CFrame.new(p), 1.5, 6, C.main, 0.2, { thin = 0.55, into = C.main })
			K.burst("starflat", K.low(floor, 0.2), 2, 9, C.hot, 0.26, { thin = 0.5, into = C.main })
			if c.power == "Winter" then K.crown(floor, 6, 3, 0.7) K.foam(floor, 16, 1)
			elseif c.power == "Spring" then K.updraft(floor, 2.4, C, 0.8, 11) K.bloomRing(floor, 5, C, 0.9)
			else K.cracks(floor, 12, C, 2) end
			if c.power == "Fall" then K.leaves(CFrame.new(p), 14, 24) K.fangRing(floor, 6, 2.6, 0.8) end
			if c.power == "Spring" then K.petals(CFrame.new(p), 22, 24) end
			if c.power == "Summer" then K.sprawl(floor, 8, C, 0.7) K.feathers(CFrame.new(p), 10, 20, C) end
		end
	end
	function api.stop()
		ending = true
		stopPull()
		task.delay(0.16, function()
			stopRun()
			chest:Destroy()
		end)
	end
	return api
end

-- ================================================================ hits and attacks
-- a hit landed on someone: they flash, a star of light, and a short freeze for weight
function Moves.hit(attacker, power, tier, targets, mine)
	local C = Config.Colors[power]
	if not C then return end
	Poser.freeze(attacker, Config.Freeze[tier])
	for _, target in targets do
		local root = target and target:FindFirstChild("HumanoidRootPart")
		if not root then continue end
		Poser.freeze(target, Config.Freeze[tier])
		Sounds.at("hit", root.Position, tier)
		local p = root.Position
		local h = Instance.new("Highlight")
		h.FillColor, h.OutlineColor, h.FillTransparency, h.OutlineTransparency = C.hot, C.main, 0.1, 0.2
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Adornee = target
		h.Parent = Fx.folder
		Fx.run(0.1 + tier * 0.05, function(u) h.FillTransparency = 0.1 + 0.9 * u h.OutlineTransparency = 0.2 + 0.8 * u end, function() h:Destroy() end)
		K.glint(p, 3.5 + tier * 2.4, C, 0.13 + tier * 0.04)
		K.burst("spikes", CFrame.new(p) * CFrame.Angles(Fx.r(0, 6), Fx.r(0, 6), 0), 0.8, 2.4 + tier, C.hot, 0.16, { thin = 0.6 })
		K.sparks(p, 8 + tier * 8, 30 + tier * 15, C)
		K.blot(p, 2.4 + tier * 1.7, C, 0.24 + tier * 0.07, { air = true })
		if tier == 3 then K.halo(p, 9, C, 0.26) end
		Fx.shake(p, 0.4 + tier * 0.5)
	end
	if mine then Fx.punch(-Config.Punch[tier] * 0.5) end
end

-- when things happen in an animation, sooner for faster attackers
local function marksOf(c, name)
	local marks = {}
	for mark, t in Poser.info(name).marks do marks[mark] = t / (c.rate or 1) end
	return marks
end

-- one hit of the melee combo: each step has its own look, and the last one lands hardest
function Moves.melee(c, step)
	local marks = marksOf(c, c.power .. "Combo" .. step)
	local C, s = Config.Colors[c.power], Config.Combo[c.power][step]
	local last = s.weight == 3
	Sounds.season(c.power, last and "wind" or "swing", c.root.Position, 0.8 + s.weight * 0.15, 0.94 + step * 0.06)
	K.at(c, math.max(0, marks.hit - 0.03), function()
		Sounds.season(c.power, last and "finish" or "strike", c.root.Position, 0.7 + s.weight * 0.3, 0.92 + step * 0.05)
		if c.mine then Fx.punch(({ 1.5, 3, 8 })[s.weight]) end
	end)
	if last then
		K.at(c, marks.hit, function()
			local p = Fx.floor(c.root.Position + c.dir * s.ahead, c.char)
			K.blot(p, s.wide * 2.6, C, 1.3)
			K.seal(p, s.wide * 0.95, C, 1.3, { spin = 0.4 })
			K.clouds(p, 7, 3.4, s.wide * 1.3, C, 1)
			K.Myth.mark(c, p + V(0, 1.4, 0), s.wide * 0.95, C, 0.7)
		end)
	end
	SEASONS[c.power].Combo[step](c, C, marks)
end

function Moves.attack(c, tier)
	local marks = marksOf(c, c.power .. "Range" .. tier)
	if c.mine then K.at(c, marks.hit or 0, function() Fx.punch(Config.Punch[tier]) end) end
	K.at(c, math.max(0, (marks.hit or 0) - 0.06), function() Sounds.season(c.power, TIERS[tier], c.root.Position, 0.7 + tier * 0.3) end)
	if tier == 3 then
		K.at(c, marks.hit or 0, function()
			local floor = Fx.floor(c.root.Position, c.char)
			local C = Config.Colors[c.power]
			K.seal(floor, 8, C, 1.6, { spin = 0.6 })
			K.clouds(floor, 6, 3.6, 9, C, 1)
			K.Myth.clouds(floor, 9, C, 1.6, 5)
			K.Myth.embers(floor, 6, C, 16)
		end)
	end
	SEASONS[c.power].Range[tier](c, Config.Colors[c.power], marks)
end

-- ================================================================ the support move
function Moves.support(c)
	local marks = Poser.info(c.power .. "Support").marks
	Sounds.season(c.power, "support", c.root.Position, 1)
	K.at(c, marks.cast, function()
		local floor = Fx.floor(c.root.Position, c.char)
		K.seal(floor, 7.5, Config.Colors[c.power], 1.5, { spin = 0.5 })
		K.Myth.behind(c.power, c.root, 9, 0.95, { high = 2, into = 0.16, leave = 0.35, turn = 50 })
		K.Myth.clouds(floor, 7.5, Config.Colors[c.power], 1.8, 6)
		K.Myth.embers(floor, 5, Config.Colors[c.power], 20)
		K.scroll(c.root, 3.7, Config.Colors[c.power], 1.25, { high = -1.6, rise = 1.2, tall = 0.62, spin = 2 })
	end)
	Support.Cast[c.power](c, Config.Colors[c.power], marks)
end

-- what shows while it lasts; returns stop()
function Moves.buff(c, time, aura)
	local stop = Support.wear(c, Config.Colors[c.power], c.power, time)
	if aura then aura.level = 1.4 end
	return function()
		stop()
		if aura then aura.level = 1 end
		if c.root.Parent then Sounds.season(c.power, "fade", c.root.Position, 0.6) end
	end
end

-- the ultimate, the player's own fall and the pose after a win
Moves.ultimate, Moves.fell, Moves.victory = Legend.ultimate, Legend.fell, Legend.victory

return Moves
