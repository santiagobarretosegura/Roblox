-- Summer: the blazing sun and the vermilion bird. Everything bursts outward, hard and bright; fire follows it, it is not all of it.
local Config = require(script.Parent.Config)
local K = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)
local Beasts = require(script.Parent.Beasts)

local r, V, CF, ANG, UP, WHITE, FORWARD, LOW = K.r, K.V, K.CF, K.ANG, K.UP, K.WHITE, K.FORWARD, K.LOW
local at, ahead, around, low = K.at, K.ahead, K.around, K.low
local S = { Combo = {}, Range = {} } -- Combo: the looks of each hit of the melee combo

-- fire that streams off a flying phoenix
local function burning(size)
	return K.carrier({
		{ "flame", { rate = 38, size = { 0, size * 1.1, 0.3, size * 1.5, 1, size * 0.2 }, life = { 0.25, 0.55 }, speed = { 0, size * 1.5 }, color = { Color3.fromRGB(255, 150, 50), Color3.fromRGB(255, 80, 16), Color3.fromRGB(200, 26, 8) }, bright = 2.4, le = 0.4, spread = K.ALL, rot = { 0, 360 }, z = -1.5, erode = { 0, 0, 1, 0.8 } } },
		{ "feather", { rate = 15, size = { 0, 0, 0.15, size * 0.42, 0.8, size * 0.32, 1, 0 }, life = { 0.6, 1.2 }, speed = { 1, 5 }, color = { Color3.fromRGB(255, 220, 140), Color3.fromRGB(255, 90, 20) }, bright = 3, le = 0.5, spread = K.ALL, rot = { 0, 360 }, spin = { -180, 180 }, accel = V(0, -5, 0), drag = 1.5 } },
		{ "spark", { rate = 36, size = { 0, 0.34, 1, 0 }, squash = 1.8, streak = true, life = { 0.3, 0.7 }, speed = { 3, 14 }, color = { Color3.fromRGB(255, 226, 170), Color3.fromRGB(255, 92, 20) }, bright = 4, le = 0.9, spread = K.ALL, accel = V(0, -14, 0) } },
	})
end

-- a round seal of fire on something: cf is its middle, facing up
local function sun(cf, size, C, d) K.seal(cf, size, C, d, { spin = 3 }) end

-- the spirit hovers over the player while a button is held
function S.spirit(b, c, t, n)
	Beasts.fly(b, { t = t, beat = t * 0.7, power = 0.28, lift = 0.55 + n * 0.12, tuck = 0.35, neck = 0.1, tail = 0.9 })
	b.place(c.root.CFrame * CF(0, 5.4 + n * 0.9, 0.6) * ANG(0.3, 0, 0), 0.4 + n * 0.15) -- over the head, never in front of the player
end

-- the bird circles in, closer and faster, dives into the ground, and rises again behind the player with its wings wide open
function S.charge(c, C, marks, aura, floor)
	local span = marks.burst - marks.gather
	at(c, marks.gather, function()
		local host, done = burning(0.9)
		Beasts.show("Phoenix", C, span - 0.05, function(b, u, t)
			local function spot(v)
				local e, w = -v * v * 10 - 0.6, Fx.lerp(13, 4.5, Fx.inn(v, 1.6))
				return floor + V(math.cos(e) * w, 2 + 7 * math.sin(math.min(1, v) * 3.14) ^ 1.2 - math.max(0, v - 0.85) * 20, math.sin(e) * w)
			end
			local p, q = spot(u), spot(u + 0.02)
			Beasts.fly(b, { t = t, beat = t * 2, power = 0.8, lift = 0.15, tuck = 0.25 + 0.6 * u * u })
			b.place(CFrame.lookAt(p, q) * ANG(0, 0, 0.55), 0.55)
			host.WorldCFrame = CF(p)
		end, { into = 0.25, leave = 0.16, done = done })
		for k = 1, 6 do at(c, span * k / 7, function() K.feathers(CF(floor + around(r(0, 1), 1) * r(4, 7)), 3, 10, C, { accel = V(0, 10, 0) }) end) end
	end)
	at(c, marks.burst - 0.06, function()
		local base = c.root.CFrame
		local host, done = burning(2.6)
		local d = Config.Charge.Summer - marks.burst - 0.3
		Beasts.show("Phoenix", C, d, function(b, u, t)
			local rise = Fx.out(math.min(1, t / 0.6), 3)
			local go = math.max(0, (t - (d - 0.45)) / 0.45)
			local open = Fx.pop(math.clamp((t - 0.05) / 0.4, 0, 1))
			Beasts.fly(b, { t = t, beat = 0.25 + math.max(0, t - 0.5) * 0.9, power = 0.2 + open * 0.4, lift = 0.1 + open * 0.55, tuck = 1.35 * (1 - open), neck = 0.1 - rise * 0.35, head = -0.25, tail = -0.45, claws = -1.3 })
			local p = base * CF(0, -6 + rise * 12.4 + go * go * 9 + math.sin(t * 2.4) * 0.3, 5)
			b.place(p * ANG(0.98 + 0.05 * math.sin(t * 3), 0, 0), 1.45 + 0.35 * rise)
			host.WorldCFrame = p
		end, { into = 0.18, leave = 0.45, done = done, glow = 2.2 })
		K.feathers(CF(floor + V(0, 5, 0)), 36, 40, C)
	end)
end

-- third: a spinning kick, and the phoenix sweeps through with it, talons first
S.Combo[3] = function(c, C, m)
	at(c, m.hit - 0.05, function()
		local look = c.root.CFrame.LookVector
		local p = c.root.Position + look * 2 + V(0, 0.6, 0)
		local face = ahead(p, look)
		sun(face * CF(0, 0, -2.6) * ANG(math.pi / 2, 0, 0), 4.6, C, 0.36)
		K.arc(face * ANG(0, 0, 0.18), 5.4, C, 0.3, 0.9, -0.7)
		K.arc(face * CF(0, 0.3, 0) * ANG(0, 0, 0.3), 6.2, C, 0.34, 1.1, -0.6, { claws = true, tall = 0.9 })
		local host, done = burning(1)
		Beasts.show("Phoenix", C, 0.46, function(b, u, t)
			local a = Fx.lerp(-1.9, 1.5, Fx.out(u, 1.7))
			local q = face * V(math.sin(-a) * -5.6, 0.9 + u * 1.2, -math.cos(a) * 5.2 + 1)
			local dir = face:VectorToWorldSpace(V(math.cos(a), 0.12, math.sin(a)))
			Beasts.fly(b, { t = t, beat = 0.2 + t * 2.2, power = 0.7, lift = 0.3, tuck = 0.5, claws = 1.2 })
			b.place(CFrame.lookAt(q, q + dir) * ANG(0, 0, -0.75), 0.85)
			host.WorldCFrame = CF(q)
		end, { into = 0.07, leave = 0.16, done = done })
		K.boom(ahead(p + look * 2, look) * FORWARD, 4, 2.6, 26, { spread = Vector2.new(30, 30), life = { 0.4, 0.7 } })
		K.flames(face * FORWARD, 12, 1.8, 34, C, { spread = Vector2.new(46, 30), life = { 0.2, 0.4 } })
		K.sparks(face * FORWARD, 26, 54, C, { spread = Vector2.new(46, 40) })
		K.sprawl(Fx.floor(p + look * 2, c.char), 6, C, 0.5)
		K.feathers(CF(p + look * 3), 8, 18, C)
		K.flash(p + look * 2.4, 4.5, C, 0.12)
		Fx.light(p, C.light, 18, 4, 0.35)
		Fx.shake(p, 0.9)
	end)
end

-- fourth: a backflip kick, and a phoenix tears straight up out of the ground
S.Combo[4] = function(c, C, m)
	at(c, m.hit - 0.03, function()
		local look = c.root.CFrame.LookVector
		local floor = Fx.floor(c.root.Position + look * 4.6, c.char)
		K.flash(floor + V(0, 2, 0), 8, C, 0.14)
		K.sweep(floor, 20, C, 0.45, 2)
		K.cracks(floor, 13, C, 2.2)
		K.sprawl(floor, 10, C, 0.75)
		sun(low(floor, 0.25), 9, C, 0.7)
		K.burst("starflat", low(floor, 0.2), 2, 9, C.hot, 0.22, { thin = 0.4, into = C.main })
		local up = CF(floor) * ANG(math.pi / 2, 0, 0)
		for i, layer in { { "beamSilk", C.main, 5.6 }, { "beamVeil", C.dark, 6.6 }, { "beamThreads", C.main, 6 }, { "beamSilk", C.deep, 7.4 } } do
			local spin = i % 2 == 0 and 11 or -8
			Fx.shape(layer[1], layer[2], 0.66, function(part, u, t)
				Fx.fade(part, Fx.inn(u, 2))
				local w = layer[3] * (0.4 + 0.6 * Fx.out(math.min(1, u * 3), 3)) * (1 - u * 0.35)
				Fx.place(part, up * ANG(0, 0, t * spin + i), V(w, w, 15 * Fx.out(math.min(1, u * 2.4), 2.5)))
			end)
		end
		local face = ahead(floor, look)
		local host, done = burning(2)
		Beasts.show("Phoenix", C, 0.95, function(b, u, t)
			local k = Fx.out(u, 2.2)
			local open = Fx.pop(math.clamp((t - 0.05) / 0.26, 0, 1))
			Beasts.fly(b, { t = t, beat = 0.25 + math.max(0, t - 0.3) * 1.9, power = 0.75, lift = 0.05 + open * 0.3, tuck = 1.5 * (1 - open), tail = -0.1, neck = 0.1 })
			local q = face * CF(0, -3 + k * 17, 0)
			b.place(q * ANG(1.38, t * 2.2, 0), 0.95 + k * 0.25)
			host.WorldCFrame = q
		end, { into = 0.1, leave = 0.3, done = done, glow = 3 })
		local side = ahead(floor + V(0, 3.6, 0), look) * ANG(0, 0, math.pi / 2)
		K.arc(side, 5.4, C, 0.32, 0.9, -0.7)
		K.boom(CF(floor + V(0, 1, 0)), 7, 4.2, 40, { spread = Vector2.new(14, 14), drag = 3, life = { 0.6, 1 } })
		K.sparks(CF(floor), 40, 72, C, { spread = Vector2.new(24, 24) })
		K.feathers(CF(floor + V(0, 5, 0)), 24, 26, C)
		Fx.rocks(floor, 9, 26, 0.7, 2.4, c.char, C.main)
		Fx.light(floor + V(0, 4, 0), C.light, 30, 5, 0.7)
		Fx.shake(floor, 1.8)
		task.delay(0.2, K.smoke, floor + V(0, 4, 0), 8, 3.4, 9, C)
	end)
end

-- first and second: the arms cut across like burning wings, one and then the other
for step = 1, 2 do
	local way = step == 1 and -1 or 1
	S.Combo[step] = function(c, C, m)
		at(c, m.hit - 0.04, function()
			local look = c.root.CFrame.LookVector
			local p = c.root.Position + V(0, 0.8, 0)
			local face = ahead(p, look)
			K.arc(face * ANG(0, 0, way * -0.4), 6, C, 0.26, way * 1.25, way * -0.9)
			K.flames(face * CF(0, 0, -2) * ANG(0, way * -0.5, 0) * FORWARD, 9, 1.7, 30, C, { spread = Vector2.new(44, 18), life = { 0.18, 0.36 } })
			K.sparks(face * FORWARD, 14, 48, C, { spread = Vector2.new(44, 24) })
			K.feathers(CF(p + look * 4), 7, 20, C)
			K.flash(p + look * 4.2, 3.2, C, 0.1)
			-- the bird itself passes through with the blow, one great wing leading
			Beasts.show("Phoenix", C, 0.32, function(b, u, t)
				local a = way * Fx.lerp(1.5, -1.3, Fx.out(u, 1.7))
				local q = face * V(math.sin(-a) * 4.6, 0.4 + u * 0.8, -math.cos(a) * 4.6 + 0.6)
				local dir = face:VectorToWorldSpace(V(way * math.cos(a), 0.1, -way * math.sin(a)))
				Beasts.fly(b, { t = t, beat = 0.3 + t * 2, power = 0.4, lift = 0.7, tuck = 0.2 })
				b.place(CFrame.lookAt(q, q + dir) * ANG(0, 0, way * 0.9), 0.55)
			end, { into = 0.05, leave = 0.14 })
			Fx.light(p, C.light, 14, 3, 0.25)
			Fx.shake(p, 0.6)
		end)
	end
end

-- fifth: up on the wings, and the heel comes down like an axe with the bird on it
S.Combo[5] = function(c, C, m)
	local floor0 = Fx.floor(c.root.Position, c.char)
	local look = c.dir
	at(c, m.hit * 0.25, function()
		K.sweep(floor0, 10, C, 0.3, 1)
		local d = m.hit * 0.75
		Beasts.show("Phoenix", C, d + 0.1, function(b, u, t)
			local dive = math.clamp((t / d - 0.62) / 0.38, 0, 1)
			local open = Fx.pop(math.min(1, t / 0.1))
			Beasts.fly(b, { t = t, beat = 0.25 + t * 2.6, power = 0.6 * (1 - dive), lift = 0.5 - dive * 0.3, tuck = 1.2 * (1 - open) + dive, tail = 0.2 })
			local torso = c.char:FindFirstChild("UpperTorso") or c.root
			b.place(CF(torso.Position + V(0, 1.6 - dive, 0) - look * (1.4 - dive * 3)) * c.root.CFrame.Rotation * ANG(Fx.lerp(0.5, -1.1, dive), 0, 0), 0.85)
		end, { into = 0.06, leave = 0.06, glow = 3 })
	end)
	at(c, m.hit, function()
		local p = Fx.floor(c.root.Position + look * 4.5, c.char)
		K.explode(c, p + V(0, 0.8, 0), 8.5, C)
		sun(low(p, 0.3), 9, C, 0.8)
		K.cracks(p, 17, C, 2.4)
		Fx.crater(p, 5, 1.8, c.char)
		Fx.rocks(p, 10, 28, 0.8, 3, c.char, C.main)
		K.feathers(CF(p + V(0, 2, 0)), 26, 34, C)
		local side = ahead(p + V(0, 4, 0), look) * ANG(0, 0, math.pi / 2)
		K.arc(side, 6.4, C, 0.34, 1.4, -0.6)
		for i = -1, 1 do -- three tongues of fire race on through the ground
			local dir = CFrame.fromAxisAngle(UP, i * 0.45) * look
			for k = 1, 3 do task.delay(0.04 + k * 0.05, function() K.geyser(Fx.floor(p + dir * (2 + k * 3.4), c.char), 6.4 - k, C, r(0.5, 0.75)) end) end
		end
		Fx.shake(p, 3)
	end)
end
-- light: three burning feathers thrown like knives, closing in on one spot
S.Range[1] = function(c, C, m)
	at(c, m.hit, function()
		K.muzzle(c, C, 2.4)
		K.feathers(CF(K.hand(c).Position), 5, 14, C)
		for i = -1, 1 do
			local host, done = K.carrier({
				{ "flame", { rate = 70, size = { 0, 0.9, 1, 0.1 }, life = { 0.14, 0.3 }, speed = { 0, 1.5 }, color = { C.main, C.deep }, bright = 2.6, le = 0.5, spread = K.ALL, rot = { 0, 360 }, erode = { 0, 0, 1, 0.8 } } },
				{ "spark", { rate = 26, size = { 0, 0.26, 1, 0 }, squash = 2, streak = true, life = { 0.25, 0.5 }, speed = { 2, 9 }, color = { C.hot, C.main }, bright = 4, le = 0.9, spread = K.ALL } },
			})
			local spear = K.Flow.lance(C)
			K.fly(c, 1, function(cf, t, _, u)
				local off = math.sin(math.min(1, u) * math.pi) * i * 2.6
				local q = cf * CF(off, math.sin(u * math.pi) * (i == 0 and 1.6 or 0.5), 0)
				spear.set(q * CF(0, 0, 5) * ANG(0, 0, t * 14), V(0.8, 0.8, 6) * math.min(1, 0.3 + t * 8), 1)
				host.WorldCFrame = q
			end, function(p)
				spear.free() done()
				if i == 0 then
					K.explode(c, p, 5, C)
					K.feathers(CF(p), 12, 22, C)
				end
			end)
		end
	end)
end

-- medium: a firebird that dives into its target
S.Range[2] = function(c, C, m)
	at(c, m.hit, function()
		K.muzzle(c, C, 4.6)
		K.sweep(Fx.floor(c.root.Position, c.char), 12, C, 0.35, 1)
		local host, done = burning(1.6)
		local b = Beasts.spawn("Phoenix")
		local silk = Fx.mesh("beamSilk", C.main)
		local river, from = K.Myth.breath(C, true), K.hand(c).Position
		local light = Fx.light(host, C.light, 22, 4)
		local gap = 0
		K.fly(c, 2, function(cf, t, dt, u)
			local k = Fx.pop(math.clamp(t * 7, 0.15, 1))
			b.light(t < 0.07 and C.hot or nil)
			b.glow(2.6)
			Beasts.fly(b, { t = t, beat = t * 3.4, power = 0.85, lift = 0.15, tuck = 0.3 + 0.35 * u, tail = 0.05 })
			local q = cf * CF(0, math.sin(u * math.pi) * 1.2 + 0.4, 0)
			b.place(q * ANG(0, 0, math.sin(t * 6) * 0.25), 0.72 * k)
			Fx.place(silk, q * CF(0, 0, 6 * k + 1) * ANG(0, 0, t * 12), V(1.6, 1.6, 6 * k))
			host.WorldCFrame = q
			river.set(from, q.Position, 1.25, 0.9 * math.min(1, t * 8), t) -- the bird rides a beam of fire
			gap += dt
			if gap > 0.06 then gap = 0 K.halo(q.Position, 5, C, 0.28) K.boom(CF(q.Position), 1, 2.2, 3, { life = { 0.4, 0.7 } }) end
		end, function(p)
			Fx.free(silk) light:Destroy() done()
			b.free()
			Fx.run(0.28, function(u, t) river.set(from:Lerp(p, u ^ 1.5), p, 1.4 * (1 - u), 1 - u * u, t) end, river.free)
			K.explode(c, p, 10, C, true)
			K.feathers(CF(p), 34, 40, C)
			local g = Fx.floor(p, c.char)
			Beasts.show("Phoenix", C, 0.8, function(n, u, t) -- it rises again out of the fire
				Beasts.fly(n, { t = t, beat = 0.25 + t * 1.7, power = 0.8, lift = 0.35, tuck = 1.2 * (1 - Fx.pop(math.min(1, t / 0.25))), claws = -1 })
				n.place(CFrame.lookAt(g + V(0, Fx.out(u, 2) * 13, 0), g + c.dir + V(0, 40, 0)) * ANG(0, 0, t * 2), 0.75)
			end, { into = 0.1, leave = 0.3, glow = 3 })
		end)
	end)
end

-- heavy: the sun phoenix. It forms behind the player and flies through everything ahead
S.Range[3] = function(c, C, m)
	local reach = 78
	local floor0 = Fx.floor(c.root.Position, c.char)
	at(c, m.rise, function()
		K.cracks(floor0, 13, C, 2.4)
		K.sprawl(floor0, 9, C, 0.8)
		local chest = Fx.point(c.root)
		K.pull(chest, C, m.hit - m.rise, 1.4)
		task.delay(2, chest.Destroy, chest)
	end)
	local dir = V(c.dir.X, math.clamp(c.dir.Y, -0.02, 0.5), c.dir.Z).Unit
	local total = m.stop - m.rise + 0.25
	at(c, m.rise, function()
		local start = c.root.Position
		local face = CFrame.lookAt(V(), dir)
		local host, done = burning(2.6)
		local light = Fx.light(host, C.light, 40, 5)
		local rings, step = 0, 0
		Beasts.show("Phoenix", C, total, function(b, u, t)
			local wait = m.hit - m.rise
			local fly = math.clamp((t - wait) / (m.stop - m.hit), 0, 1)
			local form = math.min(1, t / wait)
			local d = Fx.lerp(3, reach, fly ^ 1.15)
			local open = Fx.pop(math.clamp((form - 0.1) / 0.6, 0, 1))
			Beasts.fly(b, { t = t, beat = t < wait and 0.25 or 0.25 + (t - wait) * 1.9, power = 0.3 + 0.5 * open, lift = 0.45 * open - fly * 0.1, tuck = 1.4 * (1 - open) + fly * 0.18, neck = -0.1, claws = fly > 0.8 and 0.8 or -0.8 })
			local p = start + dir * d + V(0, 2.5 + open * 5.4 - math.min(1, fly * 2.5) * 3.2, 0)
			b.place(CF(p) * face * ANG(0.35 * (1 - math.min(1, fly * 4)), 0, math.sin(t * 3) * 0.12), (0.8 + 1.05 * form) * (1 + fly * 0.25))
			host.WorldCFrame = CF(p)
			if fly > 0 and d > rings then
				rings = d + 9
				step += 1
				local ground, hit = Fx.floor(V(p.X, start.Y, p.Z), c.char)
				sun(CF(p) * face * ANG(math.pi / 2, 0, 0), 13, C, 0.5)
				K.halo(p, 24, C, 0.4)
				if hit then
					K.sprawl(ground, 13, C, 0.8)
					K.cracks(ground, 13, C, 2.4)
					K.sweep(ground, 26, C, 0.4, 1)
					Fx.rocks(ground, 4, 24, 0.9, 5, c.char, C.main)
					local side = face.RightVector
					for s = -1, 1, 2 do
						task.delay(r(0.03, 0.12), K.geyser, ground + side * s * r(4, 8), r(7, 11), C, r(0.6, 0.9))
						K.boom(CF(ground + side * s * r(2, 5) + V(0, 2, 0)), 1, 6, 6)
					end
				end
				Fx.shake(p, 2)
			end
		end, { into = 0.22, leave = 0.12, glow = 3.6, done = function() done() light:Destroy() end })
	end)
	at(c, m.hit, function()
		K.flash(c.root.Position + dir * 3, 14, C, 0.16)
		sun(CFrame.lookAt(c.root.Position + dir * 3, c.root.Position + dir * 9) * ANG(math.pi / 2, 0, 0), 9, C, 0.42)
		K.halo(c.root.Position + dir * 3, 26, C, 0.45)
		K.sweep(floor0, 30, C, 0.5, 2)
		K.burst("dome", low(floor0), 4, 13, C.main, 0.5, { spin = 2, tr = 0.1, into = C.deep })
		K.feathers(CF(c.root.Position), 30, 44, C)
		Fx.crater(floor0, 6, 2.2, c.char)
		Fx.shake(c.root.Position, 2.6)
		if c.mine then Fx.darkFrame(0.06) end
	end)
	at(c, m.stop, function()
		local p = c.root.Position + dir * reach
		K.explode(c, Fx.floor(p, c.char) + V(0, 2, 0), 22, C, true)
		K.feathers(CF(p), 60, 70, C)
	end)
end

return S
