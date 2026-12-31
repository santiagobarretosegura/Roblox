-- Autumn: ivory stone, amber leaves and the white tiger. Heavy and rooted: everything comes out of the ground and stands.
local Config = require(script.Parent.Config)
local K = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)
local Beasts = require(script.Parent.Beasts)

local r, V, CF, ANG, UP, FORWARD, LOW = K.r, K.V, K.CF, K.ANG, K.UP, K.FORWARD, K.LOW
local at, ahead, around, low = K.at, K.ahead, K.around, K.low
local S = { Combo = {}, Range = {} } -- Combo: the looks of each hit of the melee combo

local function earthy(size)
	return K.carrier({
		{ "smoke", { rate = 16, size = { 0, size * 0.8, 1, size * 2.3 }, life = { 0.45, 0.9 }, speed = { 0, size * 1.4 }, color = { Color3.fromRGB(236, 218, 184), Color3.fromRGB(176, 138, 94) }, bright = 1.05, le = 0, li = 0.6, tr = { 0, 1, 0.12, 0.5, 1, 1 }, spread = K.ALL, rot = { 0, 360 }, z = -1.2, erode = { 0, 0, 1, 0.7 } } },
		{ "leaf", { rate = 11, size = { 0, 0, 0.1, 0.7, 0.8, 0.6, 1, 0 }, life = { 0.8, 1.5 }, speed = { 2, 8 }, bright = 1.3, le = 0.1, li = 0.3, spread = K.ALL, rot = { 0, 360 }, spin = { -300, 300 }, accel = V(0, -6, 0), drag = 1.5 } },
		{ "spark", { rate = 20, size = { 0, 0.2, 0.5, 0.34, 1, 0 }, squash = 3, streak = true, life = { 0.2, 0.45 }, speed = { 3, 12 }, color = Color3.fromRGB(255, 190, 90), bright = 3, le = 0.8, spread = K.ALL } },
	})
end

function S.spirit(b, c, t, n)
	Beasts.prowl(b, { t = t, rear = 0.28 + n * 0.05, left = 0.55 + math.sin(t * 5) * 0.1, right = 0.2, roar = n >= 3 and 0.7 + math.sin(t * 9) * 0.2 or 0.25, neck = -0.1 })
	local size = 0.45 + n * 0.2 -- prowls at the player's side
	b.place(c.root.CFrame * CF(-3.2 - n * 1.1, -3 + 2.45 * size, -0.6), size)
end

-- the tiger circles the player like a guard, then rears up behind them, great and shining, and roars
function S.charge(c, C, marks, aura, floor)
	local span = marks.burst - marks.gather
	local start = c.root.CFrame
	at(c, marks.gather * 0.5, function()
		local host, done = earthy(0.8)
		Beasts.show("Tiger", C, span - 0.02, function(b, u, t)
			local a = 2.2 + u * 6 + u * u * 2.4
			local d = Fx.lerp(11, 6.5, u)
			local p = floor + start:VectorToWorldSpace(V(math.cos(a) * d, 0, math.sin(a) * d))
			local dir = start:VectorToWorldSpace(V(-math.sin(a), -0.02, math.cos(a)))
			Beasts.prowl(b, { t = t, run = t * 1.9, gallop = 1, roar = 0.2, roll = 0.12 })
			b.place(CFrame.lookAt(p, p + dir) * CF(0, 2.3 + math.abs(math.sin(t * 5.97)) * 0.4, 0), 0.92)
			host.WorldCFrame = CF(p + V(0, 1.5, 0))
		end, { into = 0.25, leave = 0.2, done = done })
		for k = 1, 5 do at(c, span * k / 6, function() K.leaves(CF(floor + around(r(0, 1), 1) * r(4, 7)), 3, 13, { accel = V(0, 9, 0) }) end) end
	end)
	at(c, marks.burst - 0.12, function()
		local host, done = earthy(1.6)
		local d = Config.Charge.Fall - marks.burst - 0.2
		Beasts.show("Tiger", C, d, function(b, u, t)
			local up = Fx.out(math.min(1, t / 0.4), 2.4)
			local roar = math.clamp((t - 0.16) / 0.18, 0, 1) * math.clamp((d - 0.35 - t) / 0.25, 0, 1)
			Beasts.prowl(b, { t = t, rear = 0.5 * up, left = 0.75 * up + math.sin(t * 5) * 0.08, right = 0.42 * up, roar = roar, neck = -0.15 * up, head = -0.12, turn = 0.12 })
			local p = start * CF(0.6, -1 + up * 5.6, 7 - up * 1.2)
			b.place(p, 1.75 + 0.3 * up)
			host.WorldCFrame = p
		end, { into = 0.18, leave = 0.4, done = done })
	end)
	at(c, marks.burst + 0.06, function() -- the roar itself
		local mouth = start * CF(0, 9, -1)
		for i = 0, 3 do
			task.delay(i * 0.13, function()
				if not c.root.Parent then return end
				K.seal(mouth * CF(0, 0, -i) * ANG(math.pi / 2, 0, 0), 5 + i * 3.4, C, 0.45, { seen = 0.45 })
				Fx.shake(mouth.Position, 1.2)
			end)
		end
	end)
	at(c, marks.burst, function()
		K.rubble(floor + V(0, 1, 0), 14, 34, 1.3)
		K.leaves(CF(floor + V(0, 4, 0)), 30, 44)
		K.cracks(floor, 22, C, 2.6)
	end)
end

-- first: one claw swipe, and the tiger's paw swings with it
S.Combo[1] = function(c, C, m)
	at(c, m.hit - 0.05, function()
		local look = c.root.CFrame.LookVector
		local p = c.root.Position + look * 1.2 + V(0, 0.7, 0)
		local face = ahead(p, look)
		K.arc(face * ANG(0, 0, -0.42), 6.4, C, 0.3, -1.1, 0.7, { claws = true, tall = 1.15 })
		K.arc(face * ANG(0, 0, -0.42), 5.2, C, 0.24, -0.9, 0.6)
		local host, done = earthy(1)
		Beasts.show("Tiger", C, 0.42, function(b, u, t)
			local k = Fx.out(u, 2.4)
			local swing = Fx.out(math.min(1, t / 0.18), 2)
			Beasts.prowl(b, { t = t, rear = 0.25, right = 1.25 - swing * 0.9, left = 0.4, push = 0.7, roar = 0.8, turn = 0.25 - swing * 0.4 })
			local q = face * CF(1.4 - k * 1.2, 0.9, 2.6 - k * 6.4)
			b.place(q * ANG(0, 0.25, -0.1), 0.95)
			host.WorldCFrame = q
		end, { into = 0.06, leave = 0.2, done = done, tr = 0.08 })
		K.sparks(face * FORWARD, 14, 44, C, { spread = Vector2.new(40, 40) })
		for s = -1, 1 do K.pillar(Fx.floor(p + look * (s == 0 and 5.6 or 4) + look:Cross(UP) * s * 2.4, c.char), look + UP + look:Cross(UP) * s * 0.5, s == 0 and 4.4 or 3, 0.4, 0.04) end
		K.dust(CF(p + look * 2) , 5, 2.4, 12, { life = { 0.4, 0.8 } })
		K.leaves(CF(p + look * 3), 9, 20)
		K.flash(p + look * 3, 4.6, C, 0.12)
		K.sweep(Fx.floor(p + look * 2, c.char), 11, C, 0.35, 1)
		Fx.light(p, C.light, 16, 3, 0.3)
		Fx.shake(p, 0.9)
	end)
end

-- second: the other paw comes back across
S.Combo[2] = function(c, C, m)
	at(c, m.hit - 0.05, function()
		local look = c.root.CFrame.LookVector
		local p = c.root.Position + look * 1.2 + V(0, 0.7, 0)
		local face = ahead(p, look)
		K.arc(face * ANG(0, 0, 0.42), 6.6, C, 0.3, 1.1, -0.7, { claws = true, tall = 1.15 })
		K.arc(face * ANG(0, 0, 0.42), 5.2, C, 0.24, 0.9, -0.6)
		Beasts.show("Tiger", C, 0.4, function(b, u, t)
			local k = Fx.out(u, 2.4)
			local swing = Fx.out(math.min(1, t / 0.18), 2)
			Beasts.prowl(b, { t = t, rear = 0.25, left = 1.25 - swing * 0.9, right = 0.4, push = 0.7, roar = 0.8, turn = -0.25 + swing * 0.4 })
			b.place(face * CF(-1.4 + k * 1.2, 0.9, 2.6 - k * 6.4) * ANG(0, -0.25, 0.1), 0.95)
		end, { into = 0.06, leave = 0.2, tr = 0.08 })
		K.sparks(face * FORWARD, 14, 44, C, { spread = Vector2.new(40, 40) })
		K.dust(CF(p + look * 2), 5, 2.4, 12, { life = { 0.4, 0.8 } })
		K.leaves(CF(p + look * 3), 10, 22)
		K.flash(p + look * 3, 4.6, C, 0.12)
		Fx.light(p, C.light, 16, 3, 0.3)
		Fx.shake(p, 0.9)
	end)
end

-- third: both claws rake up out of the ground, and the ground comes with them
S.Combo[3] = function(c, C, m)
	at(c, m.hit - 0.04, function()
		local look = c.root.CFrame.LookVector
		local side = look:Cross(UP)
		local p = c.root.Position + look * 1.5
		local floor = Fx.floor(p, c.char)
		for s = -1, 1, 2 do K.arc(ahead(p + side * s * 1.5 + V(0, 0.8, 0), look) * ANG(0, 0, -math.pi / 2 + s * 0.22), 5.8, C, 0.34, -1.2, 0.9, { claws = true, tall = 0.8 }) end
		for k = 0, 3 do -- fangs erupt in a line that runs forward
			for s = -1, 1, 2 do
				K.pillar(Fx.floor(p + look * (2 + k * 2.6) + side * s * (1.2 + k * 0.55), c.char), look * 0.5 + UP + side * s * 0.5, 4 + k * 0.7, 0.4, k * 0.045)
			end
		end
		K.cracks(floor + look * 4, 11, C, 1.6)
		K.dust(floor + look * 3 + V(0, 0.6, 0), 8, 2.8, 17, { spread = LOW, life = { 0.6, 1.1 } })
		K.leaves(CF(floor + look * 3), 16, 30, { spread = Vector2.new(30, 180) })
		Fx.rocks(floor + look * 4, 6, 26, 0.7, 2, c.char)
		K.flash(p + look * 3.4 + V(0, 1, 0), 5, C, 0.12)
		Fx.light(p, C.light, 20, 3, 0.35)
		Fx.shake(p, 1.6)
	end)
end

-- fourth: the player pounces and the white tiger lands with them, both paws first
S.Combo[4] = function(c, C, m)
	local floor0 = Fx.floor(c.root.Position, c.char)
	local look = c.dir
	at(c, m.hit * 0.12, function()
		local start = c.root.Position
		local d = m.hit * 0.88
		local host, done = earthy(2)
		K.dust(floor0 + V(0, 0.5, 0), 6, 2.6, 15, { spread = LOW, life = { 0.5, 1 } })
		Beasts.show("Tiger", C, d + 0.62, function(b, u, t)
			local k = math.min(1, t / d)
			local after = math.max(0, t - d)
			local p = V(start.X, 0, start.Z) + look * Fx.lerp(-1.5, 6.5, k)
			local high = floor0.Y + (after > 0 and 2.7 or 2.7 + (1 - k) * 3 + 7.4 * math.sin(math.min(1, k * 1.02) * math.pi) ^ 0.9)
			local reach = after > 0 and 0.3 or k < 0.6 and Fx.lerp(0.3, 1.25, k / 0.6) or Fx.lerp(1.25, 0.3, (k - 0.6) / 0.4)
			Beasts.prowl(b, { t = t, rear = after > 0 and -0.1 or Fx.lerp(0.5, -0.55, k), left = reach, right = reach * 0.85, push = after > 0 and 0 or 0.8, roar = 1, neck = 0.15 })
			p = V(p.X, high, p.Z)
			b.place(CFrame.lookAt(p, p + look), 1.18)
			host.WorldCFrame = CF(p)
		end, { into = 0.1, leave = 0.32, done = done })
	end)
	at(c, m.hit, function()
		local p = Fx.floor(c.root.Position + look * 4.5, c.char)
		K.quake(c, p + V(0, 1, 0), 10.5, C)
		K.fangRing(p, 8.5, 4.2, 1)
		K.cracks(p, 20, C, 2.6)
		Fx.crater(p, 6.4, 2, c.char)
		Fx.rocks(p, 12, 30, 0.9, 4, c.char)
		K.leaves(CF(p + V(0, 2, 0)), 30, 38)
		for i = -1, 1 do -- three claw marks torn on ahead
			local dir = CFrame.fromAxisAngle(UP, i * 0.3) * look
			local _, yaw = ahead(V(), dir):ToOrientation()
			Fx.ground("claw", Fx.floor(p + dir * 6, c.char), 2, { size = { 0, 4, 0.05, 9, 1, 9 }, color = { C.hot, C.main, C.deep }, bright = 2.6, le = 0.4, tr = { 0, 0, 0.6, 0.15, 1, 1 }, rot = math.deg(-yaw), lift = 0.2 })
		end
		Fx.shake(p, 3.4)
	end)
end
-- light: two ivory fangs thrown side by side like a bite, with claw light around them
S.Range[1] = function(c, C, m)
	at(c, m.hit, function()
		K.muzzle(c, C, 2.6)
		local host, done = earthy(0.7)
		local parts = {}
		for i = 1, 3 do parts[i] = K.Flow.lance(C) end
		K.fly(c, 1, function(cf, t)
			for i, p in parts do -- three claws of light, side by side
				p.set(cf * CF((i - 2) * 0.5, (i - 2) * 1.1, 5 + math.abs(i - 2) * 0.8) * ANG(0, 0, t * 12), V(0.7, 0.7, 6) * math.min(1, 0.3 + t * 8), 1)
			end
			host.WorldCFrame = cf
		end, function(p)
			for _, x in parts do x.free() end
			done()
			K.quake(c, p, 5, C)
			for i = -1, 1, 2 do K.arc(ahead(p - c.dir * 3, c.dir) * ANG(0, 0, i * 0.8), 5, C, 0.3, 0.5, -0.5) end
		end)
	end)
end

-- medium: a tiger runs its target down, fangs of stone breaking out behind its feet
S.Range[2] = function(c, C, m)
	at(c, m.hit, function()
		K.muzzle(c, C, 4.6)
		K.sweep(Fx.floor(c.root.Position, c.char), 14, C, 0.35, 2)
		local host, done = earthy(2)
		local b = Beasts.spawn("Tiger")
		local light = Fx.light(host, C.light, 20, 3)
		local gap = 0
		K.fly(c, 2, function(cf, t, dt, u)
			local k = Fx.pop(math.clamp(t * 6, 0.15, 1))
			b.light(t < 0.07 and C.hot or nil)
			Beasts.prowl(b, { t = t, run = t * 2.5, gallop = 1 - math.max(0, u - 0.7) * 3, left = math.max(0, u - 0.7) * 4, right = math.max(0, u - 0.7) * 3.6, roar = 0.35 + 0.65 * math.max(0, (u - 0.55) / 0.45), rear = math.max(0, u - 0.7) * 0.8 })
			local q = cf * CF(0, 0.5 + math.abs(math.sin(t * 7.8)) * 0.5, 0)
			b.place(q, 0.95 * k)
			host.WorldCFrame = q
			gap += dt
			if gap > 0.07 then
				gap = 0
				K.halo(q.Position, 7, C, 0.3)
				local g, hit = Fx.floor(q.Position, c.char)
				if hit and q.Position.Y - g.Y < 8 then K.dust(g + V(0, 0.4, 0), 2, 2.4, 12, { spread = LOW, life = { 0.5, 1 } }) K.pillar(g + V(r(-1.4, 1.4), 0, r(-1.4, 1.4)), c.dir + UP, r(2.4, 3.8), 0.5, 0.08) end
			end
		end, function(p)
			b.free() light:Destroy() done()
			K.quake(c, p, 11, C, true)
		end)
	end)
end

-- heavy: a giant tiger rises beside the player and its roar heaves the ground up in a widening wedge
S.Range[3] = function(c, C, m)
	local reach = 78
	local floor0 = Fx.floor(c.root.Position, c.char)
	local dir = V(c.dir.X, math.clamp(c.dir.Y, -0.05, 0.4), c.dir.Z).Unit
	local start = CFrame.lookAt(c.root.Position, c.root.Position + dir)
	local chest = Fx.point(c.root)
	K.pull(chest, C, m.hit - 0.05, 1.5)
	task.delay(3, chest.Destroy, chest)
	at(c, 0.12, function()
		K.cracks(floor0, 14, C, 2.6)
		local host, done = earthy(3.4)
		Beasts.show("Tiger", C, m.stop - 0.12 + 0.35, function(b, u, t)
			local up = Fx.out(math.min(1, t / 0.4), 2.4)
			local w = t + 0.12
			local inhale = math.clamp((w - 0.3) / (m.hit - 0.3), 0, 1) * (w < m.hit and 1 or 0)
			local roar = w >= m.hit and math.clamp((m.stop + 0.1 - w) / 0.15, 0, 1) or inhale * 0.15
			Beasts.prowl(b, { t = t, rear = 0.32 * up + inhale * 0.2, left = (0.65 + 0.3 * math.sin(t * 6.5) * roar) * up, right = (0.45 - 0.3 * math.sin(t * 6.5) * roar) * up, push = roar * (0.4 + 0.3 * math.sin(t * 5)), roar = roar, neck = inhale * 0.4 - roar * 0.12, head = inhale * 0.2 - roar * 0.1 })
			local kick = w >= m.hit and math.noise(t * 30) * 0.25 or 0
			local lean = Fx.out(math.clamp((w - m.hit) / (m.stop - m.hit), 0, 1), 1.6) -- it keeps driving forward behind its roar
			local p = start * CF(-9 - lean + kick, -4 + up * 6.4 + math.sin(t * 8) * 0.25 * roar, 1 - (roar > 0.5 and 2 or 0) - lean * 9) * ANG(math.sin(t * 6) * 0.05 * roar, -0.12 - lean * 0.12, 0)
			b.place(p, 1.75 + 0.35 * up)
			host.WorldCFrame = p
		end, { into = 0.22, leave = 0.3, done = done })
	end)
	at(c, m.hit, function()
		local mouth = start * CF(-6, 4.6, -9)
		local aim = CFrame.lookAt(mouth.Position, c.root.Position + dir * reach * 0.75 + V(0, 1, 0))
		K.flash(mouth.Position, 14, C, 0.18)
		if c.mine then Fx.darkFrame(0.06) end
		Fx.crater(floor0, 7, 2.4, c.char)
		K.burst("dome", low(floor0), 5, 14, C.main, 0.5, { spin = 3, tr = 0.1, into = C.deep })
		local long = m.stop - m.hit
		for i = 1, 9 do -- row after row of fangs, driven up by the roar
			task.delay((i - 1) * long / 9, function()
				if c.cancelled or not c.root.Parent then return end
				K.halo(aim.Position + aim.LookVector * 3, 24, C, 0.3)
				for n, color in i % 2 == 1 and { C.main, C.dark } or {} do
					K.shape("roar", color, 0.55, function(part, u, t)
						local z = reach * (0.35 + 0.75 * Fx.out(u, 1.6)) * (1 - n * 0.06)
						Fx.place(part, aim * ANG(0, 0, t * (n % 2 == 0 and -5 or 6) + i + n * 2), V(26 + u * 8, 22 + u * 6, z))
					end, { tr = n == 2 and 0.45 or 0.05, hold = 1.5 })
				end
				K.sparks(aim * FORWARD, 12, 130, C, { spread = Vector2.new(15, 15), drag = 0.5, life = { 0.3, 0.6 } })
				K.leaves(aim * CF(0, 0, -6) * FORWARD, 7, 95, { spread = Vector2.new(18, 18), drag = 0.6, life = { 0.7, 1.3 } })
				K.dust(aim * CF(0, 0, -8) * FORWARD, 4, 5, 95, { spread = Vector2.new(15, 15), life = { 0.5, 0.95 } })
				Fx.shake(c.root.Position, 2.3)
				local g, hit = Fx.floor(c.root.Position + V(dir.X, 0, dir.Z).Unit * reach * i / 9.5, c.char)
				if hit then
					K.sweep(g, 18 + i * 2, C, 0.4, 1)
					Fx.rocks(g, 5, 30, 0.9, 5, c.char)
					if i % 2 == 0 then K.cracks(g, 13 + i, C, 2) end
					local ahead_ = V(dir.X, 0, dir.Z).Unit
					local side = ahead_:Cross(UP)
					local wide = 2 + i * 0.9
					for s = -1, 1 do K.pillar(Fx.floor(g + side * s * wide * r(0.8, 1.1), c.char), ahead_ + UP + side * s * 0.4, r(4.5, 6.5) + i * 0.35, 0.8, r(0, 0.05)) end
					K.arc(CF(g + V(0, 4, 0)) * ANG(r(-0.3, 0.3), r(0, 6), r(-0.6, 0.6)), 8, C, 0.3, 0.8, -0.8, { claws = true })
				end
			end)
		end
	end)
	at(c, m.stop, function() K.quake(c, Fx.floor(c.root.Position + dir * reach, c.char) + V(0, 2, 0), 20, C, true) end)
end

return S
