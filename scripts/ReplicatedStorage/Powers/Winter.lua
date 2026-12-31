-- Winter: deep still water, moonlit silver and the black tortoise with its snake. Slow, round, unhurried shapes; the shell pattern is its sign.
local Config = require(script.Parent.Config)
local K = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)
local Beasts = require(script.Parent.Beasts)

local r, V, CF, ANG, UP, WHITE, FORWARD, LOW = K.r, K.V, K.CF, K.ANG, K.UP, K.WHITE, K.FORWARD, K.LOW
local at, ahead, around, low = K.at, K.ahead, K.around, K.low
local S = { Combo = {}, Range = {} } -- Combo: the looks of each hit of the melee combo
local PALE = Color3.fromRGB(176, 200, 222)

local function wet(size)
	return K.carrier({
		{ "splash", { rate = 16, size = { 0, size * 0.8, 1, size * 2 }, life = { 0.4, 0.7 }, speed = { 0, size }, bright = 1.4, le = 0.1, li = 0.3, tr = { 0, 0.1, 0.7, 0.2, 1, 1 }, spread = K.ALL, rot = { 0, 360 }, z = -1 } },
		{ "drop", { rate = 46, size = { 0, 0.5, 0.7, 0.36, 1, 0 }, life = { 0.4, 0.8 }, speed = { 3, 15 }, bright = 1.6, le = 0.25, streak = true, squash = 0.6, spread = K.ALL, accel = V(0, -45, 0) } },
		{ "smoke", { rate = 12, size = { 0, size * 0.7, 1, size * 2 }, life = { 0.5, 1 }, speed = { 0, 2 }, color = Color3.fromRGB(186, 204, 222), bright = 1.1, le = 0.15, tr = { 0, 1, 0.15, 0.6, 1, 1 }, spread = K.ALL, rot = { 0, 360 }, z = -1.5 } },
	})
end

-- the plates of the shell, drawn in light, opening around something
-- the great snake winding round someone. o: a0 (where the head starts), way (1 or -1), girth, turn (how fast), wide(t), high(t),
-- rear(t) (how high the head stands above its own body), step(b, t)
function S.serpent(C, d, mid, o)
	local a, last = o.a0 or 0, 0
	local way = o.way or 1
	return Beasts.show("Snake", C, d, function(b, u, t)
		local w, h, up = o.wide(t), o.high(t), o.rear and o.rear(t) or 0
		a += (t - last) * (typeof(o.turn) == "function" and o.turn(t) or o.turn) / w
		last = t
		local here = mid()
		local eye = workspace.CurrentCamera.CFrame.Position - here
		local toEye = V(eye.X, 0, eye.Z).Magnitude > 0.5 and V(eye.X, 0, eye.Z).Unit or V(0, 0, 1)
		b.along(function(x) -- x runs from 0 at the nose backwards along the body
			local q = a + x / w * 1
			local neck = math.clamp(1 + x / (12 * o.girth), 0, 1)
			local out = w * (1 - 0.22 * neck * neck * math.min(1, up / 6)) + math.sin(x * 0.55 / o.girth + t * 3) * 0.35 * o.girth
			local y = h + (o.climb or 0) * x + up * neck ^ 1.7 + math.sin(x * 0.4 / o.girth + t * 2.2) * 0.3 * o.girth
			local dir = V(math.cos(q), 0, way * math.sin(q))
			if o.low then y = Fx.lerp(y, math.min(y, 0.4 * o.girth), math.clamp(dir:Dot(toEye) * 1.6, 0, 1)) end -- it dips to the ground where it passes between the camera and the player
			return here + dir * out + V(0, y, 0)
		end, 0, o.girth, { t = t, open = o.open and o.open(t) or 0.5, nod = -0.35 * math.min(1, up / 6) })
		if o.step then o.step(b, t) end
	end, { into = o.into or 0.15, leave = o.leave or 0.35, glow = o.glow or 2 })
end

local function shell(pos, size, C, d, delay)
	K.shape("hexShell", C.main, d, function(part, u, t)
		Fx.place(part, CF(pos) * ANG(0, t * 0.5, 0), size * (0.35 + 0.65 * Fx.out(math.min(1, u * 1.9), 3)))
	end, { hold = 1.6, into = C.main, tr = 0.4, delay = delay })
end

-- a whirlpool of light lying on the ground
local function pool(pos, size, d, spin, delay)
	task.delay(delay or 0, function()
		K.Flow.rings(pos, size, K.WATER, d, { spin = spin or 4, hold = 5 })
		K.Flow.swirl(pos, size * 0.85, size * 0.18, K.WATER, d, { spin = spin or 4, rise = 0 })
	end)
end

function S.spirit(b, c, t, n)
	Beasts.guard(b, { t = t, neck = 0.15 + math.sin(t * 2) * 0.08, open = n >= 3 and 0.8 or 0.2, snake = 1, hiss = n >= 2 and 0.7 or 0 })
	b.place(c.root.CFrame * CF(0, 4.2 + n * 0.7, 0.4) * ANG(0.1, 0, 0), 0.34 + n * 0.11) -- floats over the head, never in front of the player
end

-- still water spreads, silk of water climbs, and the tortoise rises behind the player with the snake high above them
function S.charge(c, C, marks, aura, floor)
	local span = marks.burst - marks.gather
	local start = c.root.CFrame
	at(c, marks.gather * 0.5, function()
		pool(floor, 10, span + 1.4, 2)
		for i = 1, 14 do -- drops hang in the air and rise
			local a, d, wait, s = r(0, 6.28), r(3.5, 8), r(0, span * 0.5), r(0.12, 0.36)
			Fx.shape("ball", i % 3 == 0 and C.odd or C.main, span, function(part, u, t)
				local k = math.max(0, t - wait) / (span - wait)
				Fx.fade(part, 0.25 + 0.75 * math.max(0, u - 0.85) / 0.15)
				local wob = 1 + math.sin(t * 9 + i) * 0.12
				Fx.place(part, CF(floor + V(math.cos(a + k * 1.4) * d, k ^ 1.3 * 6 - 0.3, math.sin(a + k * 1.4) * d)), V(s * wob, s / wob, s * wob))
			end, 0, Enum.Material.Glass)
		end
	end)
	at(c, marks.gather + 0.1, function() -- the snake climbs out of the water and winds up around the player
		local d = Config.Charge.Winter - marks.gather - 0.4
		S.serpent(C, d, function() return floor end, { low = true, a0 = 2.4, girth = 0.62, turn = 15, into = 0.35, leave = 0.5, climb = 0.2,
			wide = function(t) return 5.4 - 0.9 * math.min(1, t / d) end,
			high = function(t) return -2 + 8.5 * Fx.out(math.min(1, t / (d * 0.7)), 1.6) end,
			rear = function(t) return 2.5 * math.clamp((t - span + 0.3) / 0.4, 0, 1) end,
			open = function(t) return t > span and 1 or 0.15 end })
	end)
	at(c, marks.burst - 0.5, function()
		local host, done = wet(1.6)
		local d = Config.Charge.Winter - marks.burst + 0.05
		Beasts.show("Tortoise", C, d, function(b, u, t)
			local up = Fx.out(math.min(1, t / 0.85), 2.4)
			local down = math.max(0, (t - (d - 0.5)) / 0.5)
			Beasts.guard(b, { t = t, rear = 0.3 * up, stomp = 0.6 * up, neck = 0.3 * up, open = math.clamp((t - 0.45) / 0.25, 0, 1) * math.clamp((d - 0.5 - t) / 0.25, 0, 1), snake = up, hiss = up })
			local p = start * CF(0, -8 + up * 12.2 - down * down * 4, 8.4)
			b.place(p, 1.7)
			host.WorldCFrame = p * CF(0, -2, 0)
		end, { into = 0.3, leave = 0.5, done = done })
	end)
	at(c, marks.burst, function()
		shell(c.root.Position, 12, C, 1.3)
		K.drops(CF(floor + V(0, 2, 0)), 40, 54)
		K.glitter(floor + V(0, 4, 0), 26, 30, C)
	end)
end

-- first: an open palm. The spinning shell of the tortoise slams forward inside a jet of water
S.Combo[1] = function(c, C, m)
	at(c, m.hit - 0.03, function()
		local look = c.root.CFrame.LookVector
		local p = c.root.Position + look * 2 + V(0, 0.5, 0)
		local face = ahead(p, look)
		K.shape("jet", WHITE, 0.4, function(part, u, t)
			local w = 3.6 + 3.4 * Fx.out(u, 2)
			Fx.place(part, face * ANG(0, 0, t * 20), V(w, w, 9.5 * Fx.out(math.min(1, u * 2.4), 2)))
		end, { hold = 3 })
		Beasts.show("Tortoise", C, 0.42, function(b, u, t)
			Beasts.guard(b, { t = t, tuck = 1, snake = 0 })
			b.place(face * CF(0, 0, -1.5 - 5 * Fx.out(u, 2)) * ANG(-math.pi / 2, 0, 0) * ANG(0, t * 26, 0), 0.62)
		end, { into = 0.06, leave = 0.16 })
		K.crown(p + look * 6 - V(0, 1.5, 0), 4.5, 4.5, 0.5)
		K.splash(face * CF(0, 0, -5) * FORWARD, 4, 5, 20, { spread = Vector2.new(40, 40) })
		K.drops(face * FORWARD, 30, 62, { spread = Vector2.new(28, 28) })
		K.flash(p + look * 3, 4.8, C, 0.12)
		shell(p + look * 4, 4.2, C, 0.45)
		K.foam(Fx.floor(p + look * 3, c.char), 12, 0.8)
		Fx.light(p, C.light, 18, 3.5, 0.35)
		Fx.shake(p, 0.9)
	end)
end

-- second: the back of the hand comes round like a wave, and the snake rides on it
S.Combo[2] = function(c, C, m)
	at(c, m.hit - 0.07, function()
		local look = c.root.CFrame.LookVector
		local p = c.root.Position + V(0, 0.5, 0)
		local face = ahead(p, look)
		Beasts.show("Snake", C, 0.46, function(b, u, t) -- the snake follows the hand round
			b.along(function(x)
				local a = 1.7 - x / 4.8
				return face * V(math.sin(a) * 4.8, a * 0.35 + math.sin(x * 0.9 + t * 9) * 0.2, -math.cos(a) * 4.8)
			end, 2 + 15 * Fx.out(u, 1.8), 0.42, { t = t, open = 0.9 })
		end, { into = 0.05, leave = 0.16, glow = 2 })
		K.arc(face * ANG(0, 0, -0.14), 6.4, C, 0.34, 1.5, -1.3, { tall = 1.3 })
		K.arc(face * CF(0, -0.8, 0) * ANG(0, 0, 0.12), 5.4, C, 0.4, 1.3, -1.1, { gust = true })
		K.splash(face * CF(0, 0, -4.5) * FORWARD, 4, 4.4, 18, { spread = Vector2.new(60, 40) })
		K.drops(face * CF(0, 0, -3) * FORWARD, 26, 46, { spread = Vector2.new(60, 30) })
		K.flash(p + look * 4, 4, C, 0.11)
		K.foam(Fx.floor(p + look * 3, c.char), 12, 0.8)
		Fx.light(p, C.light, 17, 3, 0.32)
		Fx.shake(p, 0.8)
	end)
end

-- third: one low turn draws a whole circle of sea around the player
S.Combo[3] = function(c, C, m)
	at(c, m.hit - 0.1, function()
		local p = c.root.Position
		local floor = Fx.floor(p, c.char)
		S.serpent(C, 0.85, function() return floor end, { a0 = 1, girth = 0.8, turn = function(t) return 60 - 45 * math.min(1, t / 0.6) end, into = 0.06, leave = 0.3,
			wide = function(t) return 6 + 1.6 * math.min(1, t / 0.4) end, high = function() return 1.6 end, open = function() return 0.9 end })
		pool(floor, 8.5, 0.95, -11)
		K.updraft(floor, 5, C, 0.6, 9)
	end)
	at(c, m.hit, function()
		local p = c.root.Position
		local floor = Fx.floor(p, c.char)
		for k = 0, 1 do K.arc(CF(p - V(0, 0.8, 0)) * ANG(0, k * math.pi, 0.08), 7.6, C, 0.36, 1.6, -1.6) end
		K.crown(floor, 8, 4.6, 0.75, { tr = 0.05 })
		K.foam(floor, 21, 1.1)
		K.sweep(floor, 21, C, 0.42, 1)
		K.drops(CF(p), 34, 46, { spread = Vector2.new(75, 180) })
		K.halo(p, 14, C, 0.34)
		shell(p, 6, C, 0.55)
		Fx.light(p, C.light, 24, 3.4, 0.4)
		Fx.shake(p, 1.5)
	end)
end

-- fourth: everything gathered at the chest goes out through both palms: the tortoise surges forward on a breaking wave
S.Combo[4] = function(c, C, m)
	at(c, m.hit * 0.3, function()
		local chest = Fx.point(c.root)
		K.pull(chest, C, m.hit * 0.6, 0.8)
		task.delay(1.5, chest.Destroy, chest)
	end)
	at(c, m.hit - 0.03, function()
		local look = c.dir
		local p = c.root.Position + look * 2
		local floor = Fx.floor(p, c.char)
		local face = ahead(V(p.X, floor.Y, p.Z), look)
		for i, w in { { 9, 6.4, 0 }, { 13, 4.4, 0.07 } } do -- a tall wave, and a wider one behind it
			K.shape("wave", WHITE, 0.85, function(part, u)
				local h = w[2] * math.sin(math.min(1, u * 1.1 + 0.16) * math.pi) ^ 0.7
				Fx.place(part, face * CF(0, 0, -1.5 - Fx.out(u, 1.7) * (15 - i * 2)), V(w[1] + u * 5, math.max(h, 0.05), 6))
			end, { hold = 5, delay = w[3] })
		end
		Beasts.show("Tortoise", C, 0.85, function(b, u, t)
			local go = Fx.out(math.min(1, u * 1.15), 1.8)
			Beasts.guard(b, { t = t, neck = 0.25, open = 0.9, snake = 1, hiss = 1, stomp = 0.6 + 0.4 * math.sin(t * 14) })
			b.place(face * CF(0, 2.6 + math.sin(u * 3.1) * 1.6, 1 - go * 11) * ANG(0.14 - u * 0.2, 0, 0), 0.95)
		end, { into = 0.07, leave = 0.3 })
		K.splash(face * CF(0, 3, -6) * FORWARD, 8, 6, 26, { spread = Vector2.new(50, 40) })
		K.drops(face * CF(0, 2, -3) * FORWARD, 46, 66, { spread = Vector2.new(40, 40) })
		K.flash(p + look * 3, 7, C, 0.13)
		K.halo(p + look * 3, 17, C, 0.34)
		task.delay(0.14, function()
			local g = Fx.floor(floor + look * 7, c.char)
			K.drench(c, g + V(0, 0.8, 0), 9, C)
			K.crown(g, 9, 6, 0.9)
			shell(g + V(0, 2, 0), 7, C, 0.7)
			K.foam(g, 26, 1.5)
		end)
		Fx.light(p + look * 4, C.light, 30, 4, 0.5)
		Fx.shake(p, 3)
	end)
end
-- light: three bolts of pressed water
S.Range[1] = function(c, C, m)
	at(c, m.hit, function()
		K.muzzle(c, C, 2.4)
		K.splash(CF(K.hand(c).Position), 2, 2.6, 8)
		for i = -1, 1 do
			local host, done = wet(0.6)
			local spear = K.Flow.lance(C)
			local snake = i == 0 and Beasts.dragon(nil, "Snake")
			K.fly(c, 1, function(cf, t, _, u)
				local a = i * 2.094 + t * 16
				local w = 1.15 * math.sin(math.min(1, u * 1.02) * math.pi) + 0.1
				local q = cf * CF(math.cos(a) * w, math.sin(a) * w, 0)
				local len = math.min(5.5, 0.5 + t * 60)
				spear.set(q * CF(0, 0, len) * ANG(0, 0, t * 14), V(0.8, 0.8, len * 1.15), 1)
				if snake then snake.along(function(x) return cf * V(math.sin(x * 0.8 + t * 18) * 0.5 * math.min(1, -x / 3), math.cos(x * 0.6 + t * 14) * 0.3 * math.min(1, -x / 3), -x) end, 0, 0.36 * math.min(1, 0.3 + t * 9), { t = t, open = 1 }) end
				host.WorldCFrame = q
			end, function(p)
				spear.free() done()
				if snake then snake.free() end
				if i == 0 then K.drench(c, p, 5.4, C) end
			end)
		end
	end)
end

-- medium: the tortoise pulls into its shell and is thrown like a giant spinning disc
S.Range[2] = function(c, C, m)
	at(c, m.hit, function()
		K.muzzle(c, C, 4.6)
		K.foam(Fx.floor(c.root.Position, c.char), 14, 0.8)
		local host, done = wet(2)
		local b = Beasts.spawn("Tortoise")
		local swirl, tail = K.Flow.make("swirl", C), K.Flow.lance(C)
		local light = Fx.light(host, C.light, 20, 3)
		local gap = 0
		K.fly(c, 2, function(cf, t, dt)
			local k = Fx.pop(math.clamp(t * 7, 0.15, 1))
			b.light(t < 0.07 and C.hot or nil)
			Beasts.guard(b, { t = t, tuck = 1, snake = 0 })
			local q = cf * CF(0, 0.4, 0)
			b.place(q * ANG(math.sin(t * 8) * 0.16, 0, 0.3) * ANG(0, t * 27, 0), 0.74 * k)
			swirl.set(q * ANG(0, 0, 0.3) * ANG(0, t * 24, 0) * CF(0, -1.2, 0), V(3.6 * k, 2.4 * k, 3.6 * k), 1)
			local len = math.min(9, 0.5 + t * 55)
			tail.set(q * CF(0, 0, len) * ANG(0, 0, t * 14), V(2.4 * k, 2 * k, len * 1.5), 1)
			host.WorldCFrame = q
			gap += dt
			if gap > 0.07 then
				gap = 0
				K.halo(q.Position, 7, C, 0.28)
				local g, hit = Fx.floor(q.Position, c.char)
				if hit and q.Position.Y - g.Y < 8 then K.crown(g, 3.4, 3.4, 0.5) K.foam(g, 8, 0.8) end
			end
		end, function(p)
			b.free() swirl.free() tail.free() light:Destroy() done()
			K.drench(c, p, 11.5, C, true)
			local g = Fx.floor(p, c.char)
			pool(g, 12, 1.5, 7)
			shell(p, 10, C, 0.7)
			K.updraft(g, 13, C, 0.9, 7)
		end)
	end)
end

-- heavy: the tortoise rises out of the ground and rides a tidal wave over everything ahead
S.Range[3] = function(c, C, m)
	local reach = 78
	local floor0 = Fx.floor(c.root.Position, c.char)
	local dir = V(c.dir.X, 0, c.dir.Z).Unit
	local side = dir:Cross(UP)
	local chest = Fx.point(c.root)
	K.pull(chest, C, m.hit, 1.4)
	task.delay(3, chest.Destroy, chest)
	at(c, m.lift, function()
		pool(floor0 + dir * 7, 13, m.hit + 0.6, 8)
		K.foam(floor0 + dir * 7, 30, 1.2)
		K.crown(floor0 + dir * 7, 9, 6, 0.8)
		local host, done = wet(4.5)
		local light = Fx.light(host, C.light, 44, 4)
		local wait, long = m.hit - m.lift, m.stop - m.hit
		local waves = {}
		-- one great wave, a smaller one on each side, and a second one right behind
		for i, w in { { 0, 0, 34, 14, 12 }, { -15, 3, 22, 9.5, 10 }, { 15, 3, 22, 9.5, 10 }, { 0, 4, 40, 9, 9 }, { -7, 6, 24, 6, 8 }, { 7, 6, 24, 6, 8 } } do
			waves[i] = { part = Fx.mesh("wave", i > 3 and PALE or WHITE), foam = i <= 3 and Fx.mesh("waveFoam", WHITE) or nil, x = w[1], z = w[2], wide = w[3], tall = w[4], deep = w[5] }
		end
		local mark = 0
		for s = -1, 1, 2 do -- two great snakes swim through the wave, one on each side
			Beasts.show("Snake", C, wait + long + 0.1, function(b, u, t)
				local go = math.clamp((t - wait) / long, 0, 1)
				local rise = Fx.out(math.min(1, t / wait), 2)
				local far = 17 * rise + (reach - 13) * go ^ 1.1
				b.along(function(x)
					return floor0 + dir * x + side * s * (9 + math.sin(x * 0.16 + s) * 2.6) + V(0, -3 + 7.5 * rise * math.clamp((x + 14) / 14, 0, 1) + math.sin(x * 0.24 + s) * 2.4, 0)
				end, far, 1.25, { t = t, open = go > 0 and 1 or 0.3 })
			end, { into = 0.24, leave = 0.2, glow = 2 })
		end
		Beasts.show("Tortoise", C, wait + long + 0.15, function(b, u, t)
			local rise = Fx.out(math.min(1, t / wait), 2)
			local go = math.clamp((t - wait) / long, 0, 1)
			local d = 13 + (reach - 13) * go ^ 1.1 -- starts well ahead, never over the player
			local down = math.max(0, (go - 0.93) / 0.07)
			for i, w in waves do
				local q = floor0 + dir * (d - w.z) + side * (w.x * (0.75 + 0.35 * go)) - V(0, 0.4, 0)
				local wob = 1 + math.sin(t * 9 + i * 1.7) * 0.05
				local h = w.tall * rise * (0.8 + 0.3 * go) * wob * (1 - down * 0.6)
				local cf = CFrame.lookAt(q, q + dir)
				Fx.fade(w.part, down * 0.9)
				Fx.place(w.part, cf, V(w.wide * (0.6 + 0.4 * rise) * (1 + go * 0.12), math.max(h, 0.05), w.deep))
				if w.foam then
					Fx.fade(w.foam, down)
					Fx.place(w.foam, cf, V(w.wide * (0.6 + 0.4 * rise) * (1 + go * 0.12), math.max(h, 0.05) * (1 + math.sin(t * 23 + i) * 0.03), w.deep))
				end
			end
			local crest = floor0 + dir * (d - 3.5) + V(0, -6 + rise * 15 + math.sin(t * 7) * 0.7, 0)
			Beasts.guard(b, { t = t, rear = 0.12 + math.sin(t * 7) * 0.06, stomp = 0.4 + math.sin(t * 9) * 0.3, neck = 0.2, open = go > 0 and 0.9 or 0.3, snake = 1, hiss = 1 })
			b.place(CFrame.lookAt(crest, crest + dir), 1.2 + 0.55 * rise)
			host.WorldCFrame = CF(floor0 + dir * (d + 3) + V(0, 7, 0))
			if go > 0 and d > mark and go < 0.96 then
				mark = d + 7
				local g = Fx.floor(floor0 + dir * (d + 4) + V(0, 2, 0), c.char)
				for s = -1, 1 do
					K.splash(CF(g + side * s * r(7, 13) + V(0, 4 + r(0, 5), 0)), 1, r(8, 12), 8)
					K.foam(g + side * s * 10 - dir * 8, 26, 1.8)
				end
				K.drops(CF(g + V(0, 13, 0)), 20, 40, { box = V(30, 3, 3), spread = Vector2.new(60, 60) })
				K.mist(CF(g + V(0, 2, 0)), 4, 6, 18, C, { spread = LOW, life = { 0.8, 1.4 } })

				Fx.shake(g, 2.4)
			end
		end, { into = 0.24, leave = 0.12, done = function()
			for _, w in waves do Fx.free(w.part) if w.foam then Fx.free(w.foam) end end
			light:Destroy() done()
		end })
	end)
	at(c, m.hit, function()
		K.flash(floor0 + dir * 6 + V(0, 6, 0), 8, C, 0.14)
		K.sweep(floor0, 34, C, 0.5, 2)
		K.halo(floor0 + dir * 6 + V(0, 6, 0), 34, C, 0.45)
		if c.mine then Fx.darkFrame(0.06) end
		Fx.shake(floor0, 2.6)
	end)
	at(c, m.stop, function()
		local p = Fx.floor(floor0 + dir * reach + V(0, 2, 0), c.char)
		K.drench(c, p + V(0, 2, 0), 24, C, true)
	end)
end

return S
