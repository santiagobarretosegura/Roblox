-- Spring: moving air, new leaves and the azure dragon. Quick and graceful: it winds, rises and opens, and never breaks the ground.
local Config = require(script.Parent.Config)
local K = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)
local Beasts = require(script.Parent.Beasts)

local r, V, CF, ANG, UP, WHITE, FORWARD, LOW = K.r, K.V, K.CF, K.ANG, K.UP, K.WHITE, K.FORWARD, K.LOW
local at, ahead, around, low = K.at, K.ahead, K.around, K.low
local S = { Combo = {}, Range = {} } -- Combo: the looks of each hit of the melee combo
local sin, cos = math.sin, math.cos

local function lively(size)
	return K.carrier({
		{ "petal", { rate = 26, size = { 0, 0, 0.1, 0.62, 0.8, 0.5, 1, 0 }, life = { 0.9, 1.9 }, speed = { 1, 6 }, bright = 1.5, le = 0.15, li = 0.2, spread = K.ALL, rot = { 0, 360 }, spin = { -260, 260 }, accel = V(0, -5, 0), drag = 1.4 } },
		{ "smoke", { rate = 14, size = { 0, size * 0.6, 1, size * 1.9 }, life = { 0.5, 1 }, speed = { 0, 2 }, color = { Color3.fromRGB(196, 240, 218), Color3.fromRGB(110, 206, 186) }, bright = 1.2, le = 0.15, li = 0.3, tr = { 0, 1, 0.12, 0.5, 1, 1 }, spread = K.ALL, rot = { 0, 360 }, z = -1.5 } },
		{ "spark", { rate = 26, size = { 0, 0.28, 1, 0 }, squash = 2, streak = true, life = { 0.3, 0.7 }, speed = { 3, 12 }, color = { Color3.fromRGB(224, 255, 226), Color3.fromRGB(52, 204, 142) }, bright = 3, le = 0.8, spread = K.ALL } },
	})
end

-- winding up around a spot: distance along it -> position
local function coil(base, r0, r1, climb, a0, flip)
	return function(s)
		local h = s * climb
		local w = Fx.lerp(r0, r1, math.clamp(h / 14, 0, 1))
		local a = a0 + flip * s * math.sqrt(math.max(0.05, 1 - climb * climb)) / math.max(w, 0.5)
		return base + V(cos(a) * w, h, sin(a) * w)
	end
end

function S.spirit(d, c, t, n)
	local base = c.root.Position - V(0, 3.2, 0)
	local w = 2.7 + n * 0.55
	local g = 0.24 + n * 0.07
	d.along(function(s)
		local a = s / w + t * 2.6
		return base + V(cos(a) * w, math.max(-0.2, 2.2 + n * 0.5 + s * 0.13 + sin(t * 3 + s * 0.4) * 0.25), sin(a) * w)
	end, 0, g, { t = t, open = n >= 3 and 0.8 or 0.2 })
end

-- the dragon breaks out of the ground, winds up around the player and roars above them
function S.charge(c, C, marks, aura, floor)
	local start = c.root.CFrame
	at(c, marks.gather + 0.05, function()
		local host, done = lively(1.4)
		local rise = marks.burst - marks.gather - 0.05
		local d = Config.Charge.Spring - marks.gather - 0.45
		local look = start.LookVector
		local side = start.RightVector
		-- a rising coil that opens into a tall S behind the player, the head coming back over them
		local turns, w0 = 1.55, 7.4
		local pts = {}
		for i = 0, 60 do
			local v = i / 60
			local a = v * turns * 6.283 + 0.6
			local w = w0 * (1 - 0.35 * v)
			table.insert(pts, floor + look * (-1.5 * v) + (side * cos(a) + look * sin(a)) * w + V(0, -5 + 14.5 * v ^ 1.15, 0))
		end
		local top = pts[#pts]
		local lead = (top - pts[#pts - 1]).Unit
		local ending = floor + V(0, 14.6, 0) + look * 4.6
		for i = 1, 26 do
			local u = i / 26
			local v = 1 - u
			local p1, p2 = top + lead * 8 + V(0, 3, 0), ending - look * 8 + V(0, 5.5, 0)
			table.insert(pts, top * v ^ 3 + p1 * 3 * v * v * u + p2 * 3 * v * u * u + ending * u ^ 3)
		end
		local path, long = K.track(pts)
		Beasts.show("Dragon", C, d, function(b, u, t)
			local k = math.min(1, t / rise)
			local s = Fx.lerp(4, long, k ^ 0.85) + math.max(0, t - rise) * 0.5
			local leave = math.max(0, (t - (d - 0.5)) / 0.5)
			local roar = math.clamp((t - rise + 0.1) / 0.14, 0, 1) * math.clamp((d - 0.4 - t) / 0.25, 0, 1)
			b.along(function(q)
				local p = path(q)
				return p + V(0, sin(t * 2.6 - q * 0.22) * 0.35, 0)
			end, s + leave * leave * 9, 0.95, { t = t, open = 0.15 + roar, nod = roar > 0.5 and math.noise(t * 25) * 0.06 or 0, claw = roar })
			host.WorldPosition = b.head.Position
		end, { into = 0.25, leave = 0.5, done = done })
	end)
	for k = 1, 5 do at(c, marks.gather + (marks.burst - marks.gather) * k / 6, function() K.petals(CF(floor + around(r(0, 1), 1) * r(3, 6)), 4, 12, { accel = V(0, 7, 0) }) end) end
	at(c, marks.burst, function() K.petals(CF(floor + V(0, 5, 0)), 40, 40) end)
end

-- fifth: both palms; the dragon coils around the arms and snaps forward out of them
S.Combo[5] = function(c, C, m)
	at(c, m.hit - 0.08, function()
		local look = c.root.CFrame.LookVector
		local p = c.root.Position + V(0, 0.7, 0)
		local face = ahead(p, look)
		local host, done = lively(1)
		local turn = r(0, 6)
		Beasts.show("Dragon", C, 0.5, function(b, u, t)
			local s = 13 * Fx.out(math.min(1, t / 0.26), 2.2)
			b.along(function(x)
				local v = math.max(0, x)
				local w = 1.5 + 0.7 * math.min(1, v / 6) - 1.1 * math.clamp((v - 8) / 4, 0, 1)
				local a = turn + v * 0.75
				return face * V(cos(a) * w * (x < 0 and 0.1 or 1) + 0.4, sin(a) * w * (x < 0 and 0.1 or 1), 1 - math.max(0, x)) + (x < 0 and V(0, x * 0.75, x * 0.1) or V())
			end, s, 0.56, { t = t, open = math.clamp(1.4 - math.abs(t - 0.2) * 7, 0, 1), claw = 1 })
			host.WorldPosition = b.head.Position
		end, { into = 0.07, leave = 0.18, done = done, links = 24 })
	end)
	at(c, m.hit, function()
		local look = c.root.CFrame.LookVector
		local p = c.root.Position + look * 4 + V(0, 0.6, 0)
		K.arc(ahead(p - look * 3, look) * ANG(0, 0, 0.5), 6, C, 0.3, 1, -0.8, { gust = true, tall = 1.3 })
		K.flash(p, 4.8, C, 0.12)
		K.streaks(ahead(p, look) * FORWARD, 22, 66, C, { spread = Vector2.new(30, 30) })
		K.mist(CF(p), 3, 1.8, 14, C, { life = { 0.3, 0.6 } })
		K.petals(CF(p + look * 2), 18, 26)
		local g = Fx.floor(p + look * 2.5, c.char)
		K.bloomRing(g, 3.6, C, 0.6)
		K.updraft(g, 5, C, 0.5, 4)
		K.flourish(c, g + V(0, 0.8, 0), 8, C)
		K.stroke(ahead(p - look * 2, look), 17, 5, C, 0.45)
		K.halo(p, 16, C, 0.32)
		Fx.light(p, C.light, 24, 4, 0.4)
		Fx.shake(p, 2)
	end)
end

-- third: a full turn, and the dragon's long body whips around the player with a wall of rising air behind it
S.Combo[3] = function(c, C, m)
	local a0
	at(c, m.hit - 0.14, function()
		local look = c.root.CFrame.LookVector
		a0 = math.atan2(look.Z, look.X) - 2.6
		local base = Fx.floor(c.root.Position, c.char)
		local host, done = lively(1.6)
		Beasts.show("Dragon", C, 0.92, function(b, u, t)
			local w = 7.2
			local s = 6 + 46 * Fx.out(math.min(1, t / 0.62), 1.6) + math.max(0, t - 0.62) * 24
			local mid = c.root.Position
			b.along(function(x)
				local a = a0 + x / w
				local k = 1 + sin(x * 0.35) * 0.08
				return V(mid.X + cos(a) * w * k, base.Y + 2 + sin(x * 0.42 + t * 4) * 0.8 + math.max(0, x - 46) * 0.7, mid.Z + sin(a) * w * k)
			end, s, 0.82, { t = t, open = 0.8, claw = 0.6 })
			host.WorldPosition = b.head.Position
		end, { into = 0.08, leave = 0.24, done = done, links = 40 })
	end)
	at(c, m.hit - 0.05, function()
		local p = c.root.Position
		local floor = Fx.floor(p, c.char)
		for k = 0, 1 do K.arc(CF(p + V(0, k * 0.5 - 1.4, 0)) * ANG(0, k * 3.14, 0.05), 6.6, C, 0.42, 1.6, -1.8, { gust = true, tall = 0.7 }) end
		for i = 1, 9 do -- the wall follows the tail round
			local a = (a0 or 0) + i / 9 * 6.283
			local out = V(cos(a), 0, sin(a))
			task.delay(i / 9 * 0.26, function()
				local g = Fx.floor(floor + out * 8.6, c.char)
				K.updraft(g, r(5, 7.5), C, 0.6, 3.6)
				if i % 2 == 0 then K.bloom(g + out * 2 + V(0, 0.3, 0), 2, 1.1, C, 0.12) end
			end)
		end
		K.bloomRing(floor, 6, C, 0.9)
		K.sweep(floor, 28, C, 0.5, 2)
		K.halo(p, 18, C, 0.36)
		K.petals(CF(p), 44, 34, { spread = Vector2.new(85, 180) })
		K.flash(p, 6.5, C, 0.13)
		Fx.light(p, C.light, 28, 4, 0.5)
		Fx.shake(p, 2)
	end)
end

-- first and second: a cutting hand, one way and then back; a claw of wind and a dragon's tail follow it
for step = 1, 2 do
	local way = step == 1 and 1 or -1
	S.Combo[step] = function(c, C, m)
		at(c, m.hit - 0.04, function()
			local look = c.root.CFrame.LookVector
			local p = c.root.Position + V(0, 0.8, 0)
			local face = ahead(p, look)
			K.arc(face * ANG(0, 0, way * 0.42), 5.6, C, 0.24, way * 1.1, way * -0.9, { gust = true, tall = 1.2 })
			K.streaks(ahead(p + look * 2, look) * ANG(0, way * -0.6, 0) * FORWARD, 10, 50, C, { spread = Vector2.new(24, 24) })
			K.petals(CF(p + look * 4), 8, 22)
			K.flash(p + look * 4.4, 2.8, C, 0.1)
			local a0 = r(0, 6)
			Beasts.show("Dragon", C, 0.34, function(b, u, t) -- a slim dragon chases the hand
				b.along(function(x)
					local a = way * (1.5 - x / 4.6)
					return face * V(math.sin(-a) * 4.8, way * (a * 0.7) + sin(x + a0) * 0.2, -cos(a) * 4.8)
				end, 3 + 14 * Fx.out(u, 1.8), 0.3, { t = t, open = 0.8 })
			end, { into = 0.05, leave = 0.14, links = 24 })
			Fx.light(p, C.light, 12, 2.4, 0.22)
			Fx.shake(p, 0.5)
		end)
	end
end

-- fourth: a turning kick that climbs, and the air climbs with it
S.Combo[4] = function(c, C, m)
	at(c, m.hit - 0.06, function()
		local look = c.root.CFrame.LookVector
		local g = Fx.floor(c.root.Position + look * 3, c.char)
		local p = c.root.Position + look * 1.4 + V(0, 1.4, 0)
		for i = 0, 1 do K.arc(ahead(p, look) * ANG(0.2, 0, 1.15 - i * 0.35), 6.2 + i, C, 0.32, 1.3, -1.3, { gust = true, tall = 1.2 }) end
		K.updraft(g, 11, C, 0.6, 4)
		K.updraft(g, 8, C, 0.5, 6, 0.05)
		K.bloomRing(g, 4.5, C, 0.7)
		K.petals(CF(g), 20, 34, { spread = Vector2.new(20, 180) })
		K.streaks(CF(g), 14, 58, C, { spread = Vector2.new(14, 14) })
		K.flash(p + look * 2.4, 4, C, 0.11)
		K.clouds(g, 4, 2.4, 5, C, 0.8)
		Fx.light(p, C.light, 18, 3, 0.35)
		Fx.shake(p, 1.1)
	end)
end
-- light: three leaves thrown like blades, spinning, closing on one spot
S.Range[1] = function(c, C, m)
	at(c, m.hit, function()
		K.muzzle(c, C, 2.4)
		K.petals(CF(K.hand(c).Position), 5, 14)
		for i = -1, 1 do
			local host, done = lively(0.6)
			local spear = K.Flow.lance(C)
			K.fly(c, 1, function(cf, t, _, u)
				local q = cf * CF(sin(math.min(1, u) * math.pi) * i * 2.2, sin(u * math.pi) * (i == 0 and 1.5 or -0.2), 0)
				spear.set(q * CF(0, 0, 5) * ANG(0, 0, t * 14), V(0.8, 0.8, 6) * math.min(1, 0.3 + t * 8), 1)
				host.WorldCFrame = q
			end, function(p)
				spear.free() done()
				if i == 0 then K.flourish(c, p, 5.2, C) end
			end)
		end
	end)
end

-- medium: the dragon rises beside the player, looks over their shoulder and breathes a river of jade and gold
S.Range[2] = function(c, C, m)
	local flat = V(c.dir.X, 0, c.dir.Z)
	local face = CFrame.lookAt(V(), flat.Magnitude > 0.01 and flat or V(0, 0, -1))
	local pts = {}
	-- an S beside them, on the right, so the target stays in view
	local bends = { V(2, -9, -2), V(4, -6, -1), V(8.5, -2.6, 0.5), V(9.5, 1.2, -1.5), V(6, 3.4, -3), V(5.2, 6.4, -2), V(7.4, 8.2, -3.4), V(7.6, 6.6, -6.8), V(5.8, 4.4, -8.6), V(4.4, 3.4, -10) }
	for i = 2, #bends - 2 do
		local p0, p1, p2, p3 = bends[i - 1], bends[i], bends[i + 1], bends[i + 2]
		for j = 0, 7 do
			local u = j / 8
			table.insert(pts, 0.5 * (2 * p1 + (p2 - p0) * u + (2 * p0 - 5 * p1 + 4 * p2 - p3) * u * u + (3 * p1 - p0 - 3 * p2 + p3) * u ^ 3))
		end
	end
	table.insert(pts, bends[#bends - 1])
	local path, long = K.track(pts)
	local start, over, mouth = math.max(0, m.hit - 0.3), nil, nil
	at(c, start, function()
		K.Myth.clouds(Fx.floor(c.root.Position, c.char), 6, C, 1.3, 4)
		if not Beasts.ready("Dragon") then return end
		local t0 = m.hit - start
		local stop
		stop = Beasts.show("Dragon", C, 2.4, function(b, u, t)
			local rise = Fx.out(math.min(1, t / t0), 1.8)
			local kick = 0.9 * math.max(0, 1 - math.abs(t - t0) / 0.12)
			local home = face + c.root.Position
			local away = over and os.clock() - over or 0
			b.along(function(q) return home * (path(q) + V(sin(t * 2.4 - q * 0.3) * 0.15, sin(t * 3 - q * 0.25) * 0.2, 0)) end, Fx.lerp(5, long, rise) + kick + away * away * 40, 0.72, { t = t, open = t > t0 - 0.12 and not over and 1 or 0.2, claw = rise })
			mouth = (b.jaw * CF(0, 0, -1.1)).Position
			if away > 0.4 and stop then stop() end
		end, { into = 0.12, leave = 0.3 })
	end)
	at(c, m.hit, function()
		K.sweep(Fx.floor(c.root.Position, c.char), 12, C, 0.35, 1)
		local host, done = lively(1.4)
		local light = Fx.light(host, C.light, 20, 3)
		local river = K.Myth.breath(C, true)
		local hand = K.hand(c).Position
		if mouth then K.flash(mouth, 5, C, 0.14) K.halo(mouth, 9, C, 0.3) else K.muzzle(c, C, 4.4) end
		K.fly(c, 2, function(cf, t)
			river.set(mouth or hand, cf.Position, 1.5 * math.min(1, 0.4 + t * 6), 1, t)
			host.WorldPosition = cf.Position
		end, function(p)
			K.flourish(c, p, 11, C, true)
			Fx.run(0.3, function(u, t) -- the river runs on into the target for a moment, then thins away
				river.set((mouth or hand):Lerp(p, u * u), p, 1.7 * (1 - 0.8 * u), 1 - Fx.inn(u, 2), t)
			end, function() river.free() light:Destroy() done() over = os.clock() end)
		end)
	end)
end

-- heavy: the great dragon sweeps in from above the player and rides the wind in long waves, all the way down the line
S.Range[3] = function(c, C, m)
	local reach = 78
	local floor0 = Fx.floor(c.root.Position, c.char)
	local dir = V(c.dir.X, 0, c.dir.Z).Unit
	local side = dir:Cross(UP)
	at(c, m.press, function()
		K.updraft(floor0, 2.6, C, 1, 13)
		K.bloomRing(floor0, 6, C, 1)
		K.mist(floor0 + V(0, 0.4, 0), 7, 2.4, 13, C, { spread = LOW })
		Fx.shake(floor0, 0.9)
	end)
	at(c, m.hit - 0.1, function()
		local host, done = lively(4)
		local light = Fx.light(host, C.light, 40, 4)
		local long = m.stop - m.hit
		local arch = 27 -- how long each leap is
		local tall = 11.5
		local base = floor0 + dir * 5
		-- the leaps, measured once so the dragon keeps an even pace
		local table_, s, prev = {}, 0, nil
		for i = -40, 170 do
			local x = i * 0.6
			local p = base + dir * x + V(0, 2.4 + (0.5 - 0.5 * math.cos(x / arch * 2 * math.pi)) * tall * 0.72, 0) + side * sin(x * 0.13) * 4.5
			if x < 0 then p = base + dir * x * 0.7 + side * sin(x * 0.13) * 4.5 + V(0, 2.4 + 13 * (1 - math.exp(x * 0.09)), 0) end
			if prev then s += (p - prev).Magnitude end
			table.insert(table_, { s, p })
			prev = p
		end
		local zero = table_[41][1]
		local step = #table_
		local function path(q)
			q += zero
			if q <= 0 then return table_[1][2] + (table_[2][2] - table_[1][2]).Unit * q end
			local lo, hi = 1, step
			while hi - lo > 1 do
				local mid = (lo + hi) // 2
				if table_[mid][1] <= q then lo = mid else hi = mid end
			end
			local a, b = table_[lo], table_[hi]
			return a[2]:Lerp(b[2], math.clamp((q - a[1]) / math.max(0.001, b[1] - a[1]), 0, 1.5))
		end
		local finish = 0
		for _, e in table_ do if (e[2] - base):Dot(dir) <= reach - 4 then finish = e[1] - zero end end
		local mark, wave = -10, 0
		Beasts.show("Dragon", C, long + 0.55, function(b, u, t)
			local k = math.max(0, t - 0.1) / long
			local head = Fx.lerp(-4, finish, math.min(1, k) ^ 1.05) + math.max(0, k - 1) * 90
			b.along(path, head, 1.95, { t = t, open = 0.45 + 0.5 * sin(t * 6) ^ 2, claw = 0.8 })
			local h = b.head.Position
			local far = (h - base):Dot(dir)
			host.WorldPosition = h
			if far > wave * arch - 1 and k < 1.02 then -- the bottom of every wave: it skims the ground and the ground answers
				wave += 1
				local g = Fx.floor(V(h.X, floor0.Y + 2, h.Z), c.char)
				K.flash(g + V(0, 2, 0), 12, C, 0.14)
				K.bloomRing(g, 9, C, 1.3)
				K.updraft(g, 13, C, 1, 12)
				K.streaks(g + V(0, 1, 0), 26, 70, C)
				K.sweep(g, 34, C, 0.5, 2)
				K.petals(CF(g + V(0, 2, 0)), 34, 44)
				Fx.shake(g, 2)
			end
			if far > mark and k < 1 then
				mark = far + 6
				for s2 = -1, 1, 2 do
					local g, hit = Fx.floor(floor0 + dir * (far + 5) + side * s2 * r(3.5, 7.5) + V(0, 2, 0), c.char)
					if hit then
						K.updraft(g, r(6, 10), C, 0.8, 4)
						K.bloom(g + side * s2 * 2.5 + V(0, 0.3, 0), r(2.4, 4), 1.4, C, 0.2)
					end
				end
				Fx.shake(h, 1.2)
			end
		end, { into = 0.12, leave = 0.3, links = 46, done = function() done() light:Destroy() end })
	end)
	at(c, m.hit, function() if c.mine then Fx.darkFrame(0.06) end end)
	at(c, m.stop, function() K.flourish(c, Fx.floor(floor0 + dir * reach + V(0, 2, 0), c.char) + V(0, 2, 0), 21, C, true) end)
end

return S
