-- Building blocks shared by all four powers: explosions, smoke, water, stone, wind, claws, things that fly.
local Config = require(script.Parent.Config)
local Fx = require(script.Parent.Fx)
local Flight = require(script.Parent.Flight)
local Sounds = require(script.Parent.Sounds)
local Flow = require(script.Parent.Flow)
local Myth = require(script.Parent.Myth)

local r = Fx.r
local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local UP = Vector3.yAxis
local ALL = Vector2.new(180, 180)
local LOW = Vector2.new(84, 180) -- almost flat, along the ground
local WHITE = Color3.new(1, 1, 1)
local FORWARD = ANG(-math.pi / 2, 0, 0) -- turns something that points up so it points ahead

local function hand(c, side)
	return c.char:FindFirstChild((side or "Right") .. "Hand") or c.char:FindFirstChild((side or "Right") .. " Arm") or c.root
end
local function at(c, t, fn)
	task.delay(t, function()
		if c.root.Parent and not c.cancelled then fn() end
	end)
end
local function flat(v) return V(v.X, 0, v.Z).Unit end
local function ahead(p, look) return CFrame.lookAt(p, p + look) end
local function around(i, n) local a = i / n * 6.283 return V(math.cos(a), 0, math.sin(a)), a end
local function low(pos, lift) return CF(pos + V(0, lift or 0.1, 0)) end

-- ================================================================ shared building blocks
-- a shape that shoots outwards and fades. o: ease, tr, hold, spin, turn, x/y/z stretch, flat, thin, into
local function burst(name, cf, from, to, color, d, o)
	o = o or {}
	if name == "spikes" then
		local C = color
		for _, x in Config.Colors do if x.hot == color or x.main == color then C = x end end
		if typeof(C) == "table" then return Flow.hit(cf.Position, to * 0.8, C, d * 1.5) end
	end
	Fx.shape(name, color, d, function(part, u, t)
		local s = Fx.lerp(from, to, Fx.out(u, o.ease or 3.5))
		if o.into then Fx.tint(part, color:Lerp(o.into, math.min(1, u * 1.6))) end
		Fx.fade(part, Fx.lerp(name == "dome" and 0.55 or o.tr or 0, 1, Fx.inn(u, o.hold or 1.8))) -- domes stay thin, so the fight shows through
		local thin = 1 - (o.thin or 0) * u
		Fx.place(part, cf * ANG(0, (o.spin or 0) * t + (o.turn or 0), 0), V(s * thin * (o.x or 1), s * (o.y or 1) * (1 - (o.flat or 0) * u), s * thin * (o.z or 1)))
	end)
end

local function sparks(where, n, speed, C, p)
	p = p or {}
	p.size = p.size or { 0, 0.34, 0.6, 0.24, 1, 0 }
	p.squash = p.squash or 1.8
	p.streak = true
	p.speed = { speed * 0.3, speed }
	p.life = p.life or { 0.35, 0.9 }
	p.color = p.color or { C.hot, C.main, C.deep }
	p.bright, p.le = 4, 0.8
	p.spread = p.spread or ALL
	p.drag = p.drag or 2.5
	p.accel = p.accel or V(0, -26, 0)
	return Fx.emit("spark", where, n, p)
end

local function smoke(where, n, size, speed, C, p)
	p = p or {}
	p.size = { 0, size * 0.45, 0.3, size * 0.85, 1, size * 1.3 }
	p.speed = { speed * 0.3, speed }
	p.life = p.life or { 1.1, 2.3 }
	p.color = p.color or C.smoke
	p.bright, p.le, p.li = p.bright or 1, 0, p.li or 0.6
	p.tr = p.tr or { 0, 1, 0.15, 0.72, 0.6, 0.84, 1, 1 }
	p.erode = p.erode or { 0, 0, 0.4, 0.1, 1, 0.75 }
	p.spread = p.spread or ALL
	p.drag = 3
	p.accel = p.accel or V(0, 3, 0)
	p.rot = { 0, 360 }
	p.spin = { -25, 25 }
	p.z = p.z or -0.5
	return Fx.emit("smoke", where, n, p)
end

-- the moment of impact: a white star in a soft glow
local function flash(pos, size, C, d)
	d = d or 0.16
	Fx.emit("burst", pos, 2, { size = { 0, size * 0.5, 0.35, size, 1, size * 1.1 }, life = d, rot = { 0, 360 }, color = C.hot, bright = 5, le = 0.9, tr = { 0, 0, 0.5, 0.1, 1, 1 }, z = 1 })
	Fx.emit("glow", pos, 1, { size = { 0, size * 1.4, 1, size * 0.7 }, life = d * 1.8, color = C.main, bright = 2.2, le = 1, tr = { 0, 0.3, 1, 1 } })
end

-- thin rings of light standing around a blast
local function halo(pos, size, C, d)
	Fx.emit("halo", pos, 1, { size = { 0, size * 0.25, 0.4, size * 0.85, 1, size }, life = d or 0.4, color = { C.main, C.deep }, bright = 2, le = 0.6, tr = { 0, 0.25, 0.5, 0.5, 1, 1 }, rot = { 0, 360 } })
end

local function glint(where, size, C, life)
	Fx.emit("glint", where, 1, { size = { 0, 0, 0.6, size, 1, 0 }, life = life or 0.16, color = C.hot, bright = 5, le = 1, z = 2 })
end

-- thin rings of light running out over the ground
local function sweep(pos, size, C, d, n)
	for i = 1, math.min(n or 1, 2) do
		task.delay((i - 1) * 0.08, Flow.rings, pos, size * (0.5 + 0.12 * i), C, (d or 0.5) * 1.5, { into = (d or 0.5) * 1.1, hold = 1.6, spin = i % 2 == 0 and -1.2 or 1 })
	end
end

-- nothing big may stand right in front of the camera
local function blocksView(pos, h)
	local cam = workspace.CurrentCamera.CFrame.Position
	return V(pos.X - cam.X, 0, pos.Z - cam.Z).Magnitude < 3 + h * 0.6 and cam.Y < pos.Y + h + 3
end

local function trail(c, side, C, d)
	local h = hand(c, side)
	for k, w in { { 0.5, C.main, 0.28 }, { 0.16, C.hot, 0.18 } } do
		local a, b = Fx.point(h, V(w[1], -0.1, 0)), Fx.point(h, V(-w[1], -0.1, 0))
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = a, b
		local tex = script.Parent.Assets.Textures:FindFirstChild(k == 1 and "silk" or "stream")
		if tex then t.TextureContent = tex.ColorMapContent end
		t.Color = ColorSequence.new(w[2], C.deep)
		t.Transparency = NumberSequence.new(0, 1)
		t.WidthScale = NumberSequence.new(1, 0.1)
		t.Lifetime, t.LightEmission, t.LightInfluence, t.Brightness, t.FaceCamera = w[3], 0.6, 0, 3, true
		t.Parent = h
		task.delay(d, function() t.Enabled = false task.wait(0.35) t:Destroy() a:Destroy() b:Destroy() end)
	end
end

-- ================================================================ fire building blocks
-- boom: a simulated explosion that burns out into black smoke. It carries its own colors.
local function boom(where, n, size, speed, p)
	p = p or {}
	p.size = { 0, size * 0.75, 0.25, size * 1.15, 1, size * 1.7 }
	p.speed = { speed * 0.3, speed }
	p.life = p.life or { 0.8, 1.25 }
	p.color = p.color or { Color3.new(1, 0.8, 0.55), Color3.new(1, 0.62, 0.42) }
	p.bright, p.le = p.bright or 1.35, p.le or 0.12
	p.tr = p.tr or { 0, 0, 0.7, 0.12, 1, 1 }
	p.spread = p.spread or ALL
	p.drag = p.drag or 5
	p.accel = p.accel or V(0, 4, 0)
	p.rot = p.rot or { 0, 360 }
	p.spin = { -25, 25 }
	return Fx.emit("boom", where, n, p)
end

local function flames(where, n, size, speed, C, p)
	p = p or {}
	p.size = p.size or { 0, size * 0.5, 0.25, size, 1, size * 0.35 }
	p.speed = { speed * 0.35, speed }
	p.life = p.life or { 0.3, 0.65 }
	p.color = p.color or { C.main, C.main, C.deep }
	p.bright = p.bright or 2.6
	p.le = p.le or 0.45
	p.spread = p.spread or ALL
	p.drag = p.drag or 4
	p.accel = p.accel or V(0, 9, 0)
	p.rot = p.rot or { -25, 25 }
	p.spin = p.spin or { -60, 60 }
	p.erode = p.erode or { 0, 0, 0.5, 0.1, 1, 0.8 }
	return Fx.emit("flame", where, n, p)
end

local function cracks(pos, size, C, d)
	Fx.ground("crack", pos, d * 0.8, { size = { 0, size * 0.4, 0.06, size, 1, size }, color = { C.hot, C.main, C.deep, C.deep }, bright = 3, le = 0.9, tr = { 0, 0.1, 0.3, 0.5, 1, 1 }, rot = r(0, 360), lift = 0.1 })
end

-- low tongues of light running out over the floor
local function sprawl(pos, size, C, d)
	Flow.leap(pos, size * 0.8, size * 0.24, C, d)
	Flow.leap(pos, size * 0.5, size * 0.34, C, d * 0.8)
end

-- one tall tongue of light standing on the ground
local function geyser(pos, h, C, d)
	if blocksView(pos, h) then return end
	Flow.leap(pos, h * 0.34, h, C, d)
end

-- burning rocks thrown out of the blast, trailing fire
local function comet(from, v, C, size, life)
	local host = Instance.new("Attachment")
	host.Position = from
	host.Parent = workspace.Terrain
	local s1 = Fx.stream("flame", host, { rate = 70, size = { 0, size, 1, 0 }, life = { 0.2, 0.42 }, speed = { 0, 1 }, color = { C.main, C.main, C.deep }, bright = 2.2, le = 0.85, erode = { 0, 0, 1, 0.8 }, rot = { 0, 360 }, spread = ALL })
	local s2 = Fx.stream("smoke", host, { rate = 26, size = { 0, size * 0.5, 1, size * 1.7 }, life = { 0.5, 1 }, speed = { 0, 1 }, color = C.smoke, bright = 1, le = 0, tr = { 0, 1, 0.2, 0.5, 1, 1 }, rot = { 0, 360 }, z = -0.6, spread = ALL })
	Fx.run(life, function(_, t) host.Position = from + v * t + V(0, -38 * t * t, 0) end, function()
		s1() s2()
		task.delay(1.1, function() host:Destroy() end)
	end)
end

local function explode(c, pos, S, C, big)
	Sounds.season("Summer", "impact", pos, S / 9)
	flash(pos, S * 1.6, C)
	burst("spikes", CF(pos) * ANG(r(0, 6), r(0, 6), 0), S * 0.3, S * 1.45, C.hot, 0.24, { thin = 0.5, into = C.main })
	boom(pos, big and 8 or 4, S * 0.85, S * 2.4)
	flames(pos, math.floor(6 + S), S * 0.5, S * 3.6, C)
	sparks(pos, math.floor(16 + S * 3), S * 8, C)
	halo(pos, S * 3.2, C, 0.38)
	Fx.light(pos, C.light, S * 4, 6, 0.6)
	Fx.shake(pos, S * 0.24)
	task.delay(0.12, smoke, pos, math.floor(4 + S * 0.7), S * 0.9, S * 1.6, C)
	local ground = Fx.floor(pos, c.char)
	if pos.Y - ground.Y < S * 0.6 + 1 then
		sprawl(ground, S * 1.9, C, 0.7)
		burst("starflat", low(ground, 0.2), S * 0.4, S * 1.7, C.hot, 0.22, { thin = 0.4, into = C.main, turn = r(0, 6) })
		sweep(ground, S * 3.4, C, 0.45, big and 2 or 1)
		if big then
			if c.mine then Fx.darkFrame(0.06) end
			Myth.mark(c, pos, S, C)
			burst("dome", low(ground), S * 0.5, S * 2.1, C.main, 0.5, { spin = 2, tr = 0.1, into = C.deep })
			burst("dome", low(ground), S * 0.3, S * 1.5, C.dark, 0.65, { spin = -1.4, tr = 0.25, y = 1.2 })
			cracks(ground, S * 2.4, C, 3)
			Fx.crater(ground, S * 0.82, 2.4, c.char)
			Fx.rocks(ground, math.floor(8 + S * 0.7), 22 + S * 1.8, 0.6 + S * 0.09, S * 0.4, c.char, C.main)
			for i = 1, 6 do
				local out = around(i + r(-0.3, 0.3), 6)
				comet(ground + V(0, 1, 0), out * r(14, 26) * (0.6 + S / 24) + V(0, r(24, 36), 0), C, S * 0.17, r(0.7, 1))
			end
			for i = 1, 7 do
				local out = around(i + r(-0.3, 0.3), 7)
				task.delay(r(0.05, 0.22), geyser, ground + out * S * r(0.5, 0.95), S * r(0.35, 0.6), C, r(0.6, 1.1))
			end
			Fx.emit("glow", CF(ground + V(0, 0.5, 0)), 26, { box = V(S * 1.8, 0.2, S * 1.8), size = { 0, 0.2, 1, 0 }, life = { 1, 2.6 }, speed = { 1, 6 }, spread = Vector2.new(30, 30), color = { C.hot, C.main, C.deep }, bright = 4, le = 1 })
		end
	end
end
-- ================================================================ ice building blocks
local function mist(where, n, size, speed, C, p)
	p = p or {}
	p.color = p.color or C.smoke
	p.bright = p.bright or 1.15
	p.tr = p.tr or { 0, 1, 0.12, 0.55, 0.6, 0.75, 1, 1 }
	p.accel = p.accel or V(0, -1, 0)
	return smoke(where, n, size, speed, C, p)
end

local function glitter(where, n, speed, C, p)
	p = p or {}
	p.size = p.size or { 0, 0, 0.15, 0.7, 0.5, 0.2, 0.7, 0.55, 1, 0 }
	p.speed = { speed * 0.25, speed }
	p.life = p.life or { 0.6, 1.5 }
	p.color = p.color or { WHITE, C.main, C.odd }
	p.bright, p.le = 3, 0.9
	p.spread = p.spread or ALL
	p.drag = p.drag or 3
	p.accel = p.accel or V(0, -4, 0)
	p.rot = { 0, 90 }
	return Fx.emit("glint", where, n, p)
end
-- crescents of light flicked outwards
local function moons(pos, n, speed, size, C, level)
	for i = 1, n do
		local v = V(r(-1, 1), level and r(-0.05, 0.12) or r(-0.4, 0.9), r(-1, 1)).Unit * speed * r(0.5, 1)
		local s, tip = size * r(0.5, 1.1), r(-0.6, 0.6)
		local color = i % 3 == 0 and C.odd or i % 3 == 1 and C.hot or C.main
		Fx.shape("moon", color, r(0.3, 0.55), function(part, u)
			local q = pos + v * Fx.out(u, 2) * 0.45
			Fx.fade(part, Fx.inn(u, 2))
			Fx.place(part, CFrame.lookAt(q, q + v) * ANG(0, 0, tip), V(s * (1 + u), s * (1 - u * 0.8), s * 0.9))
		end)
	end
end

-- ================================================================ shapes with a life of their own
-- move(part, u, t) places it; o: tr (see-through at the start), hold (fade late = big number), into (color it cools to), delay
local function shape(name, color, d, move, o)
	o = o or {}
	local function go()
		Fx.shape(name, color, d, function(part, u, t)
			if o.into then Fx.tint(part, color:Lerp(o.into, math.min(1, u * 1.5))) end
			Fx.fade(part, Fx.lerp(o.tr or 0, 1, Fx.inn(u, o.hold or 2.4)))
			move(part, u, t)
		end)
	end
	if o.delay then task.delay(o.delay, go) else go() end
end

-- a flowing cut sweeping round. cf looks where the blow goes; from/to: angles; o.claws: three cuts side by side, like a tiger claw
local function arc(cf, size, C, d, from, to, o)
	o = o or {}
	if o.claws then
		for i = -1, 1 do Flow.cut(cf * CF(0, i * size * 0.17, 0) * ANG(0, 0, i * 0.05), size * (1 - 0.1 * math.abs(i)), C, d * 1.25, from, to, { tall = 0.5 }) end
	else
		Flow.cut(cf, size * 1.05, C, d * 1.35, from, to, { tall = o.tall or 1, double = o.gust })
	end
end

-- ================================================================ water
local function splash(where, n, size, speed, p)
	p = p or {}
	p.size = p.size or { 0, size * 0.5, 0.3, size, 1, size * 1.25 }
	p.speed = { speed * 0.35, speed }
	p.life = p.life or { 0.6, 0.95 }
	p.color = p.color or Color3.new(1, 1, 1)
	p.bright, p.le, p.li = p.bright or 1.5, p.le or 0.1, 0.25
	p.tr = p.tr or { 0, 0, 0.75, 0.1, 1, 1 }
	p.spread = p.spread or ALL
	p.drag = p.drag or 2
	p.accel = p.accel or V(0, -22, 0)
	p.rot = p.rot or { -18, 18 }
	return Fx.emit("splash", where, n, p)
end

local function drops(where, n, speed, p)
	p = p or {}
	p.size = p.size or { 0, 0.55, 0.7, 0.4, 1, 0 }
	p.speed = { speed * 0.3, speed }
	p.life = p.life or { 0.5, 1.1 }
	p.color = Color3.new(1, 1, 1)
	p.bright, p.le = 1.6, 0.25
	p.streak = true
	p.squash = p.squash or 0.7
	p.spread = p.spread or ALL
	p.drag = p.drag or 0.8
	p.accel = p.accel or V(0, -60, 0)
	return Fx.emit("drop", where, n, p)
end

local WATER = Config.Colors.Winter
local function foam(pos, size, d) Flow.rings(pos, size * 0.5, WATER, d, { spin = -0.6 }) end

-- water leaping up in a crown of bright tongues
local function crown(pos, size, tall, d, o)
	Flow.leap(pos, size * 0.85, tall * 1.25, WATER, d, o and { seen = 0.7 } or nil)
	Fx.emit("drop", CF(pos), math.floor(4 + size), { size = { 0, 0.4, 0.7, 0.3, 1, 0 }, life = { 0.4, 0.8 }, speed = { tall * 1.5, tall * 4 }, color = WHITE, bright = 1.6, le = 0.5, streak = true, squash = 0.7, spread = Vector2.new(30, 180), accel = V(0, -50, 0) })
end

-- everything a big hit of water does
local function drench(c, pos, S, C, big)
	Sounds.season("Winter", "impact", pos, S / 9)
	flash(pos + V(0, S * 0.2, 0), S * 1.4, C)
	local ground = Fx.floor(pos, c.char)
	local near = pos.Y - ground.Y < S * 0.6 + 1
	splash(CF(pos), big and 9 or 4, S * 1.1, S * 1.5, { spread = Vector2.new(60, 180) })
	drops(CF(pos), math.floor(14 + S * 3), 16 + S * 3.2, { spread = Vector2.new(80, 180) })
	halo(pos, S * 2.8, C, 0.36)
	glitter(pos, math.floor(6 + S), S * 3, C)
	Fx.light(pos, C.light, S * 4, 4.5, 0.6)
	Fx.shake(pos, S * 0.22)
	task.delay(0.1, mist, pos, math.floor(4 + S * 0.7), S * 0.8, S * 1.6, C)
	if near then
		crown(ground, S * (big and 1.05 or 0.8), S * (big and 0.95 or 0.7), big and 0.95 or 0.7)
		foam(ground, S * 3, big and 1.6 or 1)
		sweep(ground, S * 3, C, 0.45, 1)
		if big then
			if c.mine then Fx.darkFrame(0.05) end
			Myth.mark(c, pos, S, C)
			task.delay(0.09, crown, ground, S * 1.7, S * 0.55, 1.05, { tr = 0.1 })
			burst("dome", low(ground), S * 0.5, S * 2, C.main, 0.5, { spin = 2, tr = 0.1, into = C.deep })
			burst("starflat", low(ground, 0.3), S * 0.5, S * 1.8, C.hot, 0.24, { thin = 0.5, into = C.main })
			Fx.crater(ground, S * 0.85, 2.2, c.char)
			Fx.rocks(ground, math.floor(6 + S * 0.4), 20 + S * 1.5, 0.6 + S * 0.07, S * 0.4, c.char)
			for i = 1, 7 do
				local out = around(i + r(-0.2, 0.2), 7)
				task.delay(r(0.02, 0.16), splash, CF(ground + out * S * r(0.7, 1.15) + V(0, S * 0.35, 0)), 1, S * r(0.7, 1), 3)
			end
		end
	end
end

-- ================================================================ autumn: ivory stone, amber and bronze
local BRONZE = Color3.fromRGB(168, 110, 48)
-- ================================================================ leaves and wind
local function leaves(where, n, speed, p)
	p = p or {}
	p.size = p.size or { 0, 0, 0.1, 0.5, 0.8, 0.42, 1, 0 }
	p.speed = { speed * 0.3, speed }
	p.life = p.life or { 0.8, 1.6 }
	p.color = WHITE
	p.bright, p.le, p.li = 1.7, 0.1, 0.15
	p.spread = p.spread or ALL
	p.drag = p.drag or 2.2
	p.accel = p.accel or V(0, -7, 0)
	p.rot = { 0, 360 }
	p.spin = { -320, 320 }
	return Fx.emit("leaf", where, math.ceil(n * 0.65), p)
end

local function dust(where, n, size, speed, p)
	p = p or {}
	p.color = p.color or { Color3.fromRGB(232, 212, 176), Color3.fromRGB(168, 130, 88) }
	p.tr = p.tr or { 0, 1, 0.12, 0.7, 0.6, 0.84, 1, 1 }
	return smoke(where, n, size, speed, nil, p)
end

local function petals(where, n, speed, p)
	p = p or {}
	p.size = p.size or { 0, 0, 0.1, 0.32, 0.8, 0.26, 1, 0 }
	p.speed = { speed * 0.3, speed }
	p.life = p.life or { 0.8, 1.7 }
	p.color = WHITE
	p.bright, p.le, p.li = 1.5, 0.15, 0.2
	p.spread = p.spread or ALL
	p.drag = p.drag or 2.4
	p.accel = p.accel or V(1.5, -5, 1)
	p.rot = { 0, 360 }
	p.spin = { -260, 260 }
	return Fx.emit("petal", where, math.ceil(n * 0.55), p)
end

-- dark stones thrown through the light
local function rubble(pos, n, speed, size)
	for i = 1, math.ceil(n * 0.6) do
		local v = V(r(-1, 1), r(0.1, 1.3), r(-1, 1)).Unit * speed * r(0.4, 1)
		local s, turn, spin = size * r(0.4, 1.1), ANG(r(0, 6), r(0, 6), r(0, 6)), r(-10, 10)
		Fx.shape(i % 2 == 0 and "rockA" or "rockB", Color3.fromRGB(62, 52, 44), r(0.55, 0.95), function(part, u, t)
			Fx.place(part, CF(pos + v * t + V(0, -40 * t * t, 0)) * turn * ANG(spin * t, spin * t * 0.7, 0), s * (1 - math.max(0, u - 0.75) * 4))
		end, 0, Enum.Material.Slate)
	end
end

-- clear amber crystals punch out of the ground, stand, and sink back
local EARTH = Config.Colors.Fall
local function pillar(pos, lean, h, hold, delay)
	task.delay(delay or 0, function()
		if blocksView(pos, h) then return end
		Flow.leap(pos, h * 0.36, h, EARTH, 0.35 + hold, { kind = "shards" })
	end)
end

local function ringOfPillars(pos, n, reach, h, hold, delay, ignore)
	for i = 1, math.ceil(n / 2) do
		local out = around(i + r(-0.03, 0.03) * n, math.ceil(n / 2))
		pillar(Fx.floor(pos + out * reach * r(0.88, 1.12), ignore), UP, h * r(0.6, 1.2), hold + r(0, 0.22), (delay or 0) + r(0, 0.05))
	end
end

-- a whole crown of crystals closing up around a spot
local function fangRing(pos, reach, h, d, delay)
	task.delay(delay or 0, function()
		Flow.leap(pos, reach * 1.1, h * 1.3, EARTH, d, { kind = "shards" })
		dust(pos + V(0, 0.4, 0), 3, 1.2 + reach * 0.14, reach * 1.6, { spread = LOW, life = { 0.5, 1.1 } })
	end)
end

-- ================================================================ spring: air, new leaves, soft gold
-- silk of light winding upwards from the ground
local function updraft(pos, h, C, d, w, delay)
	task.delay(delay or 0, Flow.swirl, pos, (w or h * 0.7) * 0.8, h, C, d * 1.1, { spin = 7, way = r(0, 1) < 0.5 and -1 or 1 })
end

-- light opening flat over the ground
local function bloomRing(pos, size, C, d, delay)
	task.delay(delay or 0, function()
		Flow.rings(pos, size * 1.3, C, d * 1.2)
		Flow.leap(pos, size, size * 0.5, C, d * 0.8)
	end)
end

-- a small young crystal, with petals around it
local function bloom(pos, size, d, C, delay)
	task.delay(delay or 0, function()
		if blocksView(pos, size) then return end
		Flow.leap(pos, size * 0.55, size * 1.3, C, d, { kind = "shards" })
		petals(CF(pos + V(0, size * 0.2, 0)), 2, 5 + size * 2, { spread = Vector2.new(70, 180) })
	end)
end

local function quake(c, pos, S, C, big)
	Sounds.season("Fall", "impact", pos, S / 9)
	flash(pos + V(0, S * 0.15, 0), S * 1.3, C)
	local ground = Fx.floor(pos, c.char)
	dust(pos, big and 14 or 5, S * 0.6, S * 2.4)
	rubble(pos + V(0, 0.6, 0), big and 14 or 5, 16 + S * 2, 0.5 + S * 0.11)
	leaves(CF(pos), math.floor(8 + S * 1.8), S * 3)
	sparks(pos, math.floor(10 + S * 2), S * 6, C)
	for i = 1, big and 2 or 1 do -- claw marks hanging over it
		task.delay((i - 1) * 0.06, arc, CF(pos) * ANG(r(-0.4, 0.4), r(0, 6), r(-0.7, 0.7)), S * r(0.7, 0.9), C, 0.32, 0.8, -0.8, { claws = true, tall = 0.8 })
	end
	halo(pos, S * 2.8, C, 0.36)
	Fx.light(pos, C.light, S * 4, 4, 0.6)
	Fx.shake(pos, S * 0.26)
	if pos.Y - ground.Y < S * 0.6 + 1 then
		cracks(ground, S * 2.3, C, big and 3 or 1.8)
		sweep(ground, S * 3, C, 0.45, 1)
		burst("starflat", low(ground, 0.25), S * 0.4, S * 1.6, C.hot, 0.24, { thin = 0.5, into = C.main, turn = r(0, 6) })
		if big then
			if c.mine then Fx.darkFrame(0.06) end
			Myth.mark(c, pos, S, C)
			burst("dome", low(ground), S * 0.5, S * 1.9, BRONZE, 0.5, { spin = 1.6, tr = 0.1 })
			Fx.crater(ground, S * 0.85, 2.6, c.char)
			Flow.stand(ground, S * 0.7, S * 0.8, C, 0.8, { shafts = false })
			ringOfPillars(ground, 7, S * 0.55, S * 0.6, 0.85, 0.03, c.char)
			ringOfPillars(ground, 9, S * 1.0, S * 0.38, 0.75, 0.09, c.char)
			fangRing(ground, S * 1.1, S * 0.36, 1.1, 0.12)
			Fx.rocks(ground, math.floor(6 + S * 0.4), 20 + S * 1.5, 0.6 + S * 0.07, S * 0.4, c.char)
		else
			ringOfPillars(ground, 5, S * 0.34, S * 0.5, 0.5, 0, c.char)
		end
	end
end


-- long thin streaks of air
local function streaks(where, n, speed, C, p)
	p = p or {}
	p.size = p.size or { 0, 0.2, 0.4, 0.42, 1, 0 }
	p.squash = p.squash or 3.2
	p.color = p.color or { C.hot, C.main }
	p.accel = V(0, 0, 0)
	p.life = p.life or { 0.25, 0.55 }
	return sparks(where, n, speed, C, p)
end

-- where spring's power lands: the air bursts upwards in ribbons and everything around it comes into leaf
local function flourish(c, pos, S, C, big)
	Sounds.season("Spring", "impact", pos, S / 9)
	flash(pos, S * 1.3, C)
	burst("spikes", CF(pos) * ANG(r(0, 6), r(0, 6), 0), S * 0.3, S * 1.35, C.hot, 0.22, { thin = 0.65, into = C.main })
	mist(pos, math.floor(3 + S * 0.5), S * 0.7, S * 2, C, { accel = V(0, 5, 0), life = { 0.6, 1.2 } })
	streaks(pos, math.floor(14 + S * 2.4), S * 7, C)
	petals(CF(pos), math.floor(12 + S * 3), S * 3.4)
	halo(pos, S * 3, C, 0.38)
	Fx.light(pos, C.light, S * 4, 4, 0.5)
	Fx.shake(pos, S * 0.17)
	for i = 1, big and 4 or 2 do -- gusts curling away from it
		local face = CF(pos) * ANG(r(-0.4, 0.4), i * 1.571 + r(-0.3, 0.3), r(-0.7, 0.7))
		task.delay((i - 1) * 0.04, arc, face, S * r(0.75, 1), C, 0.42, 1, -1, { gust = true, tall = 1.2 })
	end
	local ground = Fx.floor(pos, c.char)
	if pos.Y - ground.Y < S * 0.6 + 1 then
		sweep(ground, S * 3.2, C, 0.5, big and 2 or 1)
		bloomRing(ground, S * 0.7, C, big and 1.1 or 0.9)
		updraft(ground, S * (big and 1.5 or 1), C, big and 1.1 or 0.7, S * 0.9)
		if big then
			if c.mine then Fx.darkFrame(0.05) end
			Myth.mark(c, pos, S, C)
			burst("dome", low(ground), S * 0.5, S * 2, C.main, 0.5, { spin = 3, tr = 0.1, into = C.deep })
			burst("starflat", low(ground, 0.25), S * 0.4, S * 1.7, C.hot, 0.24, { thin = 0.5, into = C.main })
			for i = 1, 6 do
				local out = around(i + r(-0.2, 0.2), 6)
				local p = Fx.floor(ground + out * S * r(0.8, 1.15), c.char)
				updraft(p, S * r(0.5, 0.8), C, r(0.7, 1), S * 0.3, 0.06 + r(0, 0.12))
				bloom(p + V(0, 0.3, 0), S * r(0.16, 0.26), r(1.1, 1.6), C, r(0.14, 0.32))
			end
			Flow.stand(ground, S * 0.7, S * 0.8, C, 0.8)
		end
	end
end
-- burning feathers drifting down
local function feathers(where, n, speed, C, p)
	p = p or {}
	p.size = p.size or { 0, 0, 0.1, 0.42, 0.8, 0.34, 1, 0 }
	p.speed = { speed * 0.3, speed }
	p.life = p.life or { 0.9, 2 }
	p.color = p.color or { C.hot, C.main, C.deep }
	p.bright, p.le = 3, 0.5
	p.spread = p.spread or ALL
	p.drag = p.drag or 2.6
	p.accel = p.accel or V(0, -4, 0)
	p.rot = { 0, 360 }
	p.spin = { -140, 140 }
	return Fx.emit("feather", where, math.ceil(n * 0.75), p)
end

-- ================================================================ pulled into the body while power gathers
local function pull(where, C, span, reach)
	reach = reach or 1
	local stop = Fx.stream("spark", where, { rate = 65, shape = Enum.ParticleEmitterShape.Sphere, inout = Enum.ParticleEmitterShapeInOut.Inward, style = Enum.ParticleEmitterShapeStyle.Surface, speed = { 15 * reach, 24 * reach }, life = { 0.26, 0.4 }, size = { 0, 0, 0.3, 0.32, 1, 0.05 }, squash = 2.4, streak = true, color = { C.deep, C.main, C.hot }, bright = 4, le = 0.8 })
	if span then task.delay(span, stop) end
	return stop
end

-- ================================================================ thrown things
-- flies from the hand to where it lands; draw(cframe, t, dt) every frame, land(position) once
local function fly(c, tier, draw, land, side)
	local from = hand(c, side).Position + c.dir * 1.5
	local stop = Flight.path(c.root.Position + V(0, 0.5, 0), c.dir, Config.Range[tier], Config.Width[tier], { c.char, Fx.folder })
	local d = math.max(0.04, (stop - from).Magnitude / (Config.Speed[tier] * (c.throw or 1)))
	return Fx.run(d, function(u, t, dt) draw(ahead(from:Lerp(stop, u), c.dir), t, dt, u) end, function() land(stop) end)
end

-- turns a list of points into path(distance) -> position, at an even pace; also returns how long it is
local function track(pts)
	local far = { 0 }
	for i = 2, #pts do far[i] = far[i - 1] + (pts[i] - pts[i - 1]).Magnitude end
	local n = #pts
	return function(s)
		if s <= 0 then return pts[1] + (pts[2] - pts[1]).Unit * s end
		if s >= far[n] then return pts[n] + (pts[n] - pts[n - 1]).Unit * (s - far[n]) end
		local lo, hi = 1, n
		while hi - lo > 1 do
			local mid = (lo + hi) // 2
			if far[mid] <= s then lo = mid else hi = mid end
		end
		return pts[lo]:Lerp(pts[hi], (s - far[lo]) / math.max(0.001, far[hi] - far[lo]))
	end, far[n]
end

-- a host for particle streams that follow something: host.WorldCFrame = ..., done() when over
local function carrier(streams)
	local host = Instance.new("Attachment")
	host.Parent = workspace.Terrain
	local stops = {}
	for _, s in streams do table.insert(stops, (Fx.stream(s[1], host, s[2]))) end
	return host, function()
		for _, s in stops do s() end
		task.delay(2, function() host:Destroy() end)
	end
end

local function muzzle(c, C, size, side)
	local p = hand(c, side).Position + c.dir * 1.2
	local face = ahead(p, c.dir)
	flash(p, size * 1.5, C, 0.12)
	burst("spikes", face, size * 0.3, size * 0.95, C.hot, 0.18, { thin = 0.5, z = 1.6, into = C.main })
	halo(p, size * 1.7, C, 0.24)
	sparks(face * FORWARD, math.floor(size * 3), size * 10, C, { spread = Vector2.new(36, 36) })
	Fx.light(p, C.light, size * 3, 4, 0.25)
	return p, face
end

-- ================================================================ the season's sign
-- thin rings of light on the ground (or standing, if cf says so)
local function seal(where, size, C, d, o)
	o = o or {}
	if typeof(where) == "Vector3" then return Flow.rings(where, size, C, d, { spin = o.spin, hold = o.hold }) end
	Flow.show("rings", C, d, function(u, t)
		local k = Fx.out(math.min(1, t / 0.22), 3)
		return where * ANG(0, t * (o.spin or 0.6), 0), size * (0.5 + 0.5 * k), math.min(1, t / 0.08) * (1 - Fx.inn(u, 2.4)) * (o.seen or 1)
	end)
end

-- silk that whips open around someone. root: what it follows
local function scroll(root, size, C, d, o)
	o = o or {}
	Flow.swirl(function() return root.Position + V(0, o.high or -2.5, 0) end, size, size * 1.1, C, d, { spin = 4 })
end

-- low mist rolling outwards
local function clouds(pos, n, size, reach, C, d)
	mist(pos + V(0, 0.5, 0), math.ceil(n * 0.7), size, reach * 1.3, C, { spread = LOW, life = { d * 0.7, d * 1.2 } })
end

-- a soft pool of light where a blow lands
local function blot(where, size, C, d, p)
	if p and p.air then return end
	Fx.ground("glow", where, d, { size = { 0, size * 0.5, 0.2, size, 1, size * 1.1 }, color = { C.main, C.deep }, bright = 1.6, le = 1, tr = { 0, 0.35, 0.5, 0.6, 1, 1 }, lift = 0.13 })
end

-- a spear of light shot straight ahead
local function stroke(cf, long, wide, C, d)
	Flow.show("lance", C, d, function(u)
		local k = Fx.out(math.min(1, u * 2), 2.5)
		return cf * CF(0, 0, -long * 0.35 * k), V(wide * 0.5 * (1 - 0.4 * u), wide * 0.5 * (1 - 0.4 * u), long * 0.75 * k), 1 - Fx.inn(u, 2)
	end)
end

return {
	Flow = Flow, Myth = Myth, track = track, WATER = WATER, seal = seal, scroll = scroll, clouds = clouds, blot = blot, stroke = stroke,
	r = r, V = V, CF = CF, ANG = ANG, UP = UP, ALL = ALL, LOW = LOW, WHITE = WHITE, FORWARD = FORWARD,
	hand = hand, at = at, flat = flat, ahead = ahead, around = around, low = low,
	burst = burst, shape = shape, arc = arc, sparks = sparks, smoke = smoke, flash = flash, halo = halo, glint = glint, sweep = sweep, trail = trail, blocksView = blocksView,
	boom = boom, flames = flames, cracks = cracks, sprawl = sprawl, geyser = geyser, comet = comet, explode = explode, feathers = feathers,
	mist = mist, glitter = glitter, moons = moons,
	splash = splash, drops = drops, foam = foam, crown = crown, drench = drench,
	dust = dust, petals = petals, rubble = rubble, pillar = pillar, ringOfPillars = ringOfPillars, bloom = bloom, quake = quake,
	leaves = leaves, streaks = streaks, fangRing = fangRing, updraft = updraft, bloomRing = bloomRing, flourish = flourish,
	pull = pull, fly = fly, carrier = carrier, muzzle = muzzle,
}