-- How the four support moves look. Cast: the moment it is used. Wear: what the player carries while it lasts.
-- Spring opens and rises, Summer flares outward, Autumn locks in place, Winter settles like still water.
local K = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)
local Beasts = require(script.Parent.Beasts)

local r, V, CF, ANG, WHITE, LOW = K.r, K.V, K.CF, K.ANG, K.WHITE, K.LOW
local at, low = K.at, K.low
local sin, cos = math.sin, math.cos
local Flow = K.Flow
local Support = { Cast = {}, Wear = {} }

-- a ring of young leaves opens under the feet and the dragon winds up around the player
function Support.Cast.Spring(c, C, m)
	local floor = Fx.floor(c.root.Position, c.char)
	K.updraft(floor, 2.4, C, 0.7, 8)
	at(c, m.cast, function()
		Flow.swirl(floor, 4.2, 9, C, 1.1, { spin = 6 })
		Flow.leap(floor, 4, 3, C, 0.9)
		K.updraft(floor, 3, C, 0.8, 11)
		K.sweep(floor, 20, C, 0.5, 1)
		K.glint(c.root.Position + V(0, 2, 0), 5, C, 0.2)
		K.petals(CF(floor + V(0, 1, 0)), 30, 26, { spread = Vector2.new(50, 180), accel = V(0, 3, 0) })
		K.streaks(CF(floor), 18, 42, C, { spread = Vector2.new(16, 16) })
		Fx.light(c.root.Position, C.light, 22, 3, 0.6)
		Beasts.show("Dragon", C, 0.95, function(b, u, t)
			local p = c.root.Position - V(0, 3, 0)
			b.along(function(s)
				local a, h = s / 3.3, s * 0.27
				return p + V(cos(a) * 3.3, h, sin(a) * 3.3)
			end, 4 + 34 * Fx.out(u, 1.7), 0.42, { t = t, open = 0.6 })
		end, { into = 0.1, leave = 0.3, links = 28 })
	end)
end

-- the sun wheel turns under the feet and the bird opens its wings behind the player
function Support.Cast.Summer(c, C, m)
	local floor = Fx.floor(c.root.Position, c.char)
	local chest = Fx.point(c.root)
	K.pull(chest, C, m.cast, 0.8)
	task.delay(2, chest.Destroy, chest)
	at(c, m.cast, function()
		local p = c.root.Position
		K.flash(p, 5, C, 0.12)
		Flow.rings(floor, 8, C, 0.9)
		Flow.leap(floor, 5, 7, C, 0.8)
		Flow.leap(floor, 3, 9, C, 0.7)
		Flow.swirl(floor, 4.5, 7, C, 0.9, { spin = 6 })
		K.sprawl(floor, 8, C, 0.6)
		K.flames(CF(floor + V(0, 0.5, 0)), 14, 2, 22, C, { spread = Vector2.new(70, 180) })
		K.sparks(p, 26, 46, C)
		K.feathers(CF(p), 16, 24, C)
		K.halo(p, 14, C, 0.35)
		Fx.light(p, C.light, 26, 5, 0.6)
		Fx.shake(p, 1.2)
		if c.mine then Fx.punch(5) end
		Beasts.show("Phoenix", C, 0.95, function(b, u, t)
			local open = Fx.pop(math.clamp(t / 0.26, 0, 1))
			Beasts.fly(b, { t = t, beat = 0.25 + math.max(0, t - 0.4) * 1.6, power = 0.3 + open * 0.35, lift = 0.1 + open * 0.5, tuck = 1.3 * (1 - open), neck = -0.2, tail = -0.5, claws = -1.3 })
			b.place(c.root.CFrame * CF(0, 1.6 + open * 1.2, 2.2) * ANG(1, 0, 0), 0.62)
		end, { into = 0.1, leave = 0.3, glow = 2.6 })
	end)
end

-- a stamp: ivory fangs close around the player like a gate, and the tiger plants itself at their side
function Support.Cast.Fall(c, C, m)
	local floor = Fx.floor(c.root.Position, c.char)
	local start = c.root.CFrame
	at(c, m.cast, function()
		Flow.leap(floor, 6.4, 3.8, C, 1.2, { kind = "shards" })
		Flow.swirl(floor, 5, 5, C, 1, { spin = 3 })
		K.cracks(floor, 13, C, 1.8)
		K.sweep(floor, 18, C, 0.5, 1)
		K.dust(floor + V(0, 0.4, 0), 9, 2.4, 16, { spread = LOW, life = { 0.6, 1.2 } })
		K.leaves(CF(floor + V(0, 1, 0)), 16, 18, { spread = Vector2.new(70, 180) })
		K.halo(c.root.Position, 10, C, 0.35)
		Fx.light(c.root.Position, C.light, 20, 3, 0.6)
		Fx.shake(floor, 1.7)
		Beasts.show("Tiger", C, 1.05, function(b, u, t)
			local up = Fx.out(math.min(1, t / 0.25), 2.5)
			Beasts.prowl(b, { t = t, rear = 0.08, neck = 0.15 * up, roar = math.clamp((t - 0.15) / 0.15, 0, 1) * math.clamp((0.9 - t) / 0.2, 0, 1) })
			b.place(start * CF(4.4, -3 + 2.5 * 0.85, 2.2 - up * 1.4), 0.85)
		end, { into = 0.14, leave = 0.28 })
	end)
end

-- the water goes still, a shell of light closes around the player, and drops rise instead of falling
function Support.Cast.Winter(c, C, m)
	local floor = Fx.floor(c.root.Position, c.char)
	local start = c.root.CFrame
	Flow.swirl(floor, 7, 3, C, 1.2, { close = true, spin = 3 })
	K.foam(floor, 15, 1.5)
	at(c, m.cast, function()
		local p = c.root.Position
		K.shape("hexShell", C.main, 0.85, function(part, u, t)
			local s = 1.2 + 3.4 * Fx.out(math.min(1, u * 1.8), 3)
			Fx.place(part, CF(c.root.Position) * ANG(0, t * 0.7, 0), s)
		end, { hold = 2.4, into = C.odd })
		Flow.leap(floor, 6.5, 2.6, C, 1.3, { kind = "shards" })
		Flow.swirl(floor, 5, 6, C, 1.2, { spin = 3 })
		K.sweep(floor, 17, C, 0.8, 1)
		K.halo(p, 11, C, 0.6)
		K.glitter(CF(floor), 34, 7, C, { spread = Vector2.new(70, 180), accel = V(0, 7, 0), life = { 0.9, 1.6 } })
		K.drops(CF(floor), 18, 6, { accel = V(0, 9, 0), spread = Vector2.new(70, 180), life = { 0.7, 1.2 }, drag = 1 })
		Fx.light(p, C.light, 22, 2.6, 1)
		Beasts.show("Tortoise", C, 1.35, function(b, u, t)
			local up = Fx.out(math.min(1, t / 0.5), 2)
			Beasts.guard(b, { t = t, rear = 0.12 * up, stomp = 0.15, neck = 0.25 * up, snake = up })
			b.place(start * CF(-5.2, -4.4 + up * 3.4, 0.6), 0.62)
		end, { into = 0.22, leave = 0.36 })
	end)
end

-- ================================================================ while it lasts: move(parts, t, k) with k 0..1 how much it shows
local WEAR = {
	-- Dragon's Might: a slim band of wind winding up around the body
	Spring = { { "swirl", "gold", "gold" }, function(root, p, t, k)
		p[1].set(CF(root.Position - V(0, 2.9, 0)) * ANG(0, t * 4.6, 0), V(2.5, 5.6, 2.5), k * 0.7)
		for i = 1, 2 do -- and two loops of golden silk crossing around the chest
			local s = i == 1 and 1 or -1
			p[i + 1].set(CF(root.Position + V(0, 0.4 + 0.15 * sin(t * 2 + i), 0)) * ANG(0.12 * sin(t * 1.3), t * 0.5, s * 0.5) * ANG(0, t * 3.4 * s, 0) * CF(0, -0.8, 0), V(3.2, 1.7, 3.2), k * 0.75)
		end
	end },
	-- Flame Aura: two rounds of tall flames that keep leaping around the body
	Summer = { { "licks", "licks", "lance", "lance", "lance", "lance", "lance", "lance", "lance", "lance" }, function(root, p, t, k)
		-- wings of flame at the shoulders, four long feathers a side, beating slowly
		local open = Fx.pop(math.min(1, t / 0.45))
		local beat = sin(t * 3.4) * 0.16
		for i = 1, 4 do
			for s = 0, 1 do
				local side = s == 0 and -1 or 1
				local a = (1.25 - (i - 1) * 0.42 + beat * (1.3 - i * 0.15)) * open - (1 - open) * 1.2
				local long = (10.5 - math.abs(i - 1.8) * 1.6) * (0.4 + 0.6 * open) * (1 + 0.05 * sin(t * 9 + i * 2))
				local dir = V(cos(a) * side, sin(a), 0.42 + 0.1 * i).Unit
				local heel = V(side * 0.5, 0.95 - i * 0.14, 0.75) + dir * 1.1 * open -- broad at the shoulder, thinning out to the tip
				p[2 + s * 4 + i].set(root.CFrame * CFrame.lookAt(heel, heel - dir, V(0, 0, 1)), V(1.3, 0.6, long), k * 0.9)
			end
		end
		for i = 1, 2 do
			local x = t * 1.5 + i / 2
			local u = x % 1
			local s = 1.7 + 0.5 * u
			p[i].set(CF(root.Position - V(0, 2.95, 0)) * ANG(0, i * 2.1 + math.floor(x) * 1.7 + u * 0.4, 0), V(s, 1.5 + 3.4 * u, s), k * math.sin(u * math.pi) * 0.75)
		end
	end },
	-- Tiger's Resolve: amber crystals stand guard around the feet and a slow band of light circles the chest
	Fall = { { "shards", "swirl" }, function(root, p, t, k)
		local slam = 1 + 1.4 * math.max(0, 1 - t / 0.22) ^ 2 -- they snap into place
		p[1].set(CF(root.Position - V(0, 3, 0)) * ANG(0, t * 0.5, 0), V(3.1 * slam, 1.7 + 0.12 * sin(t * 1.8), 3.1 * slam), k * 0.8)
		p[2].set(CF(root.Position - V(0, 2.2, 0)) * ANG(0, t * 1.5, 0), V(2.7, 3.4, 2.7), k * 0.6)
	end },
	-- Tortoise's Shell: the dome, faint, breathing slowly, with a lotus of ice open under it
	Winter = { { "hexShell", "lotus" }, function(root, p, t, k)
		p[1].set(CF(root.Position - V(0, 0.2, 0)) * ANG(0, t * 0.35, 0), 3.5 + 0.1 * sin(t * 2), k * 0.5)
		p[2].set(CF(root.Position - V(0, 2.95, 0)) * ANG(0, -t * 0.3, 0), V(3.3, 2.1, 3.3) * (1 + 0.03 * sin(t * 2)), k * 0.45)
	end },
}

-- the dome has no drawn edges of its own, so it is a plain see-through shape
local function piece(name, C)
	if name == "gold" then return Flow.make("swirl", C, K.Myth.GOLD) end
	if name ~= "hexShell" then return Flow.make(name, C, { thin = 0.2 }) end
	local part = Fx.mesh(name, C.main, 1)
	return {
		set = function(cf, scale, seen) Fx.fade(part, 1 - seen) if seen > 0 then Fx.place(part, cf, scale) end end,
		free = function() Fx.free(part) end,
	}
end

-- returns stop(). time: how long it will last (it blinks near the end)
function Support.wear(c, C, season, time)
	local plan = WEAR[season]
	local parts = {}
	for i, name in plan[1] do parts[i] = piece(name, C) end
	local stopMotes
	if season == "Winter" or season == "Fall" then -- the healing shows as small lights rising close to the body
		local torso = c.char:FindFirstChild("UpperTorso") or c.root
		stopMotes = Fx.stream("glint", torso, { rate = 9, life = { 0.7, 1.1 }, size = { 0, 0, 0.3, 0.6, 1, 0 }, speed = { 0.2, 0.6 }, accel = V(0, 3, 0), spread = K.ALL, color = { C.hot, C.main }, bright = 2.4, le = 0.8, locked = true, shape = Enum.ParticleEmitterShape.Box, z = 0.6 })
	end
	local over = false
	local leave = 0
	local stop
	stop = Fx.run(math.huge, function(_, t, dt)
		if not c.root.Parent then over = true leave = 1 end
		if over then leave += dt / 0.3 end
		local left = time - t
		local k = math.min(1, t / 0.2) * (1 - math.min(1, leave))
		if left < 2 and left > 0 then k *= 0.55 + 0.45 * cos(t * 14) end -- about to run out
		local close = math.clamp((workspace.CurrentCamera.CFrame.Position - c.root.Position).Magnitude / 3 - 1.4, 0, 1)
		plan[2](c.root, parts, t, k * close)
		if leave >= 1 and stop then stop() end
	end, function()
		for _, p in parts do p.free() end
		if stopMotes then stopMotes() end
	end)
	return function() over = true end
end

return Support
