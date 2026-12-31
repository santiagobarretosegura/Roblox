-- The old Chinese signs around the powers: seals with the season's character and the eight trigrams, paper talismans,
-- curling lucky clouds, lotus flowers, stones that float up, embers, and the breath of a dragon.
local Config = require(script.Parent.Config)
local Fx = require(script.Parent.Fx)
local Flow = require(script.Parent.Flow)

local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local r, sin, cos, TAU = Fx.r, math.sin, math.cos, math.pi * 2
local rgb = Color3.fromRGB
local GOLD = { body = rgb(190, 140, 62), line = rgb(255, 222, 146), thin = 0.3 }
local Myth = { GOLD = GOLD }

-- the season, and its guardian: Azure Dragon, Vermilion Bird, White Tiger, Black Warrior
local SIGN = { Spring = "\u{6625}", Summer = "\u{590F}", Fall = "\u{79CB}", Winter = "\u{51AC}" }
local NAME = { Spring = { "\u{9752}", "\u{9F8D}" }, Summer = { "\u{6731}", "\u{96C0}" }, Fall = { "\u{767D}", "\u{864E}" }, Winter = { "\u{7384}", "\u{6B66}" } }
Myth.SIGN, Myth.NAME = SIGN, NAME
local ORDER = "\u{4EE4}" -- "by command", written at the top of every talisman

local SEASON = {}
for name, C in Config.Colors do SEASON[C] = name end
local function where(x) return typeof(x) == "function" and x or function() return x end end

-- ================================================================ the seal: a round sign standing in the air
local TRIGRAMS = { { 1, 1, 1 }, { 0, 1, 1 }, { 1, 0, 1 }, { 0, 0, 1 }, { 1, 1, 0 }, { 0, 1, 0 }, { 1, 0, 0 }, { 0, 0, 0 } }
local seals = {}

local function ring(parent, size, thick, color, clear)
	local f = Instance.new("Frame")
	f.AnchorPoint, f.Position, f.Size, f.BackgroundTransparency = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(size, size), 1
	local round = Instance.new("UICorner")
	round.CornerRadius, round.Parent = UDim.new(0.5, 0), f
	local line = Instance.new("UIStroke")
	line.Thickness, line.Color, line.Transparency, line.Parent = thick, color, clear or 0, f
	f.Parent = parent
	return f
end

local function write(parent, text, size, color, edge)
	local l = Instance.new("TextLabel")
	l.AnchorPoint, l.Position, l.Size, l.BackgroundTransparency = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(size, size), 1
	l.Font, l.Text, l.TextScaled, l.TextColor3 = Enum.Font.Bodoni, text, true, color
	local s = Instance.new("UIStroke")
	s.Thickness, s.Color, s.Transparency, s.Parent = 5, edge, 0.35, l
	l.Parent = parent
	return l
end

local function build(season)
	local C = Config.Colors[season]
	local gold = season == "Winter" and rgb(214, 232, 246) or rgb(255, 222, 150)
	local part = Instance.new("Part")
	part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow, part.Transparency = "Seal", true, false, false, false, false, 1
	local gui = Instance.new("SurfaceGui")
	gui.CanvasSize, gui.LightInfluence, gui.Brightness, gui.Face = Vector2.new(700, 700), 0, 1.8, Enum.NormalId.Back
	local all = Instance.new("CanvasGroup")
	all.Size, all.BackgroundTransparency, all.GroupTransparency, all.Parent = UDim2.fromScale(1, 1), 1, 1, gui
	ring(all, 0.95, 5, gold)
	ring(all, 0.91, 2, C.main)
	ring(all, 0.62, 3, gold)
	ring(all, 0.585, 6, C.main, 0.25)
	local wheel = Instance.new("Frame")
	wheel.Size, wheel.BackgroundTransparency, wheel.Parent = UDim2.fromScale(1, 1), 1, all
	for i, bars in TRIGRAMS do
		local arm = Instance.new("Frame") -- turned around the middle of the seal
		arm.Size, arm.BackgroundTransparency, arm.Rotation, arm.Parent = UDim2.fromScale(1, 1), 1, i * 45, wheel
		for k, whole in bars do
			for half = 0, whole == 1 and 0 or 1 do
				local b = Instance.new("Frame")
				b.BorderSizePixel, b.BackgroundColor3 = 0, gold:Lerp(C.hot, 0.3)
				b.Size = UDim2.fromScale(whole == 1 and 0.13 or 0.056, 0.02)
				b.Position = UDim2.fromScale(whole == 1 and 0.435 or 0.435 + half * 0.074, 0.075 + k * 0.031)
				b.Parent = arm
			end
		end
	end
	write(all, SIGN[season], 0.5, C.hot, C.deep)
	gui.Parent = part
	return { part = part, all = all, wheel = wheel, gui = gui }
end

-- pos: its middle. It always faces the camera, so the sign can be read. o: turn, into, leave, seen, deep (how far beyond pos)
function Myth.seal(season, pos, size, d, o)
	o = o or {}
	local pool = seals[season] or {}
	seals[season] = pool
	local s = table.remove(pool) or build(season)
	local at = where(pos)
	s.part.Parent = Fx.folder
	local into, leave = o.into or 0.25, o.leave or 0.3
	return Fx.run(d, function(_, t)
		local grow, go = Fx.out(math.min(1, t / into), 3), math.clamp((t - d + leave) / leave, 0, 1)
		local k = size * (0.55 + 0.45 * grow) * (1 + 0.3 * go * go)
		s.part.Size = V(k, k, 0.05)
		local q = at()
		local cam = workspace.CurrentCamera.CFrame.Position
		local away = V(q.X - cam.X, 0, q.Z - cam.Z)
		away = away.Magnitude > 0.1 and away.Unit or Vector3.zAxis
		q += away * (o.deep or 0)
		s.part.CFrame = CFrame.lookAt(q, q + away)
		s.wheel.Rotation = (o.turn or 26) * t + 40 * grow
		s.all.GroupTransparency = 1 - (o.seen or 0.95) * math.min(1, t / into) * (1 - go)
	end, function()
		s.part.Parent = nil
		if #pool < 3 then table.insert(pool, s) else s.part:Destroy() end
	end)
end

-- behind someone, like a great moon, following them
function Myth.behind(season, root, size, d, o)
	o = o or {}
	o.deep = o.deep or 4
	return Myth.seal(season, function() return root.Position + V(0, o.high or 3, 0) end, size, d, o)
end

-- ================================================================ talismans: strips of yellow paper with cinnabar writing
local papers = {}
local function paper(season)
	local pool = papers[season]
	local p = pool and table.remove(pool)
	if p then return p end
	p = Instance.new("Part")
	p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = "Talisman", true, false, false, false, false
	p.Material, p.Color = Enum.Material.SmoothPlastic, rgb(214, 172, 92)
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui")
		g.Face, g.CanvasSize, g.LightInfluence, g.Brightness = face, Vector2.new(100, 260), 0.25, 1.2
		local edge = Instance.new("Frame")
		edge.AnchorPoint, edge.Position, edge.Size, edge.BackgroundTransparency = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.84, 0.93), 1
		local s = Instance.new("UIStroke")
		s.Color, s.Thickness, s.Parent = rgb(176, 28, 18), 4, edge
		edge.Parent = g
		local l = Instance.new("TextLabel")
		l.Size, l.BackgroundTransparency, l.Font, l.TextColor3 = UDim2.fromScale(1, 1), 1, Enum.Font.Bodoni, rgb(176, 24, 16)
		l.Text, l.TextSize, l.LineHeight = ORDER .. "\n" .. NAME[season][1] .. "\n" .. NAME[season][2], 66, 1
		l.Parent = g
		g.Parent = p
	end
	return p
end

-- they rise out of the ground around someone, circle faster and faster, and burn away
function Myth.talismans(season, pos, C, d, n, o)
	o = o or {}
	local at, big = where(pos), o.size or 1
	papers[season] = papers[season] or {}
	for i = 1, n do
		local p = paper(season)
		p.Parent = Fx.folder
		local a0, wait_, tip = i / n * TAU, i / n * 0.25, r(-0.15, 0.15)
		Fx.run(d, function(u, t)
			local k = math.clamp((t - wait_) / 0.35, 0, 1)
			local out = math.clamp((u - 0.86) / 0.14, 0, 1)
			local a = a0 + t * 1.5 + u * u * 5
			local far = (o.far or 5) * (0.6 + 0.4 * Fx.out(k, 2)) * (1 - 0.25 * u * u) + out * 2.5
			local y = -1.5 + (o.high or 4) * Fx.out(k, 2) + 0.5 * sin(t * 2.4 + i * 1.7) + u * 1.2
			local q = at() + V(cos(a) * far, y, sin(a) * far)
			local clear = math.clamp(((workspace.CurrentCamera.CFrame.Position - q).Magnitude - 4.5) / 2.5, 0, 1) -- folds away instead of covering the camera
			p.Size = V(0.95, 2.45, 0.03) * big * math.max(0.02, k * (1 - out) * clear)
			p.Color = rgb(214, 172, 92):Lerp(C.hot, out)
			p.CFrame = CFrame.lookAt(q, V(at().X, q.Y, at().Z)) * ANG(0.12 * sin(t * 5 + i), 0.25 * sin(t * 3.3 + i * 2), tip)
		end, function()
			Fx.emit("spark", p.Position, 5, { size = { 0, 0.3, 1, 0 }, speed = { 3, 12 }, life = { 0.3, 0.7 }, color = { C.hot, C.main }, bright = 4, le = 0.9, spread = Vector2.new(180, 180) })
			p.Parent = nil
			if #papers[season] < 16 then table.insert(papers[season], p) else p:Destroy() end
		end)
	end
end

-- ================================================================ lucky clouds: the curled golden clouds of old paintings
function Myth.clouds(pos, size, C, d, n, o)
	o = o or {}
	local at, way = where(pos), r(0, 1) < 0.5 and -1 or 1
	for i = 1, n or 5 do
		local a = i / (n or 5) * TAU + r(-0.35, 0.35)
		local s, y, flip, late = size * r(0.15, 0.25), size * r(0.04, 0.3) + (o.high or 0), i % 2 * math.pi, r(0, 0.18)
		Flow.show("xiang", C, d * r(0.85, 1.1), function(u, t)
			local k = Fx.out(math.min(1, t / 0.7), 2.5)
			local q = at() + V(cos(a + way * u * 0.5), 0, sin(a + way * u * 0.5)) * size * (0.5 + 0.5 * k) + V(0, y + u * size * 0.1, 0)
			local cam = workspace.CurrentCamera.CFrame.Position
			local clear = math.clamp(((cam - q).Magnitude - s * 2) / 6, 0, 1) -- never in the player's face
			return CFrame.lookAt(q, V(cam.X, q.Y, cam.Z)) * ANG(0, flip, 0.06 * sin(t * 1.7 + i)), s * (0.6 + 0.4 * k), math.clamp((t - late) / 0.3, 0, 1) * (1 - Fx.inn(u, 2.2)) * (o.seen or 0.8) * clear
		end, GOLD)
	end
end

-- a lotus opening on the ground (or in the air) under something
function Myth.lotus(pos, size, C, d, o)
	o = o or {}
	local at = where(pos)
	Flow.show("lotus", C, d, function(u, t)
		local k = Fx.pop(math.min(1, t / (o.into or 0.45)))
		return CF(at() + V(0, 0.05, 0)) * ANG(0, t * 0.35, 0), V(size * (0.35 + 0.65 * k), size * (1.25 - 0.4 * k), size * (0.35 + 0.65 * k)), math.min(1, t / 0.15) * (1 - Fx.inn(u, 3)) * (o.seen or 0.85)
	end, { body = o.body or C.main:Lerp(C.odd, 0.45), line = C.hot, thin = 0.2 })
end

-- stones that come loose from the ground, float, and are let go
function Myth.stones(pos, size, C, d, n, o)
	o = o or {}
	local at = where(pos)
	for i = 1, n do
		local a, far, s, high = i / n * TAU + r(-0.3, 0.3), size * r(0.7, 1.2), size * r(0.045, 0.12), size * r(0.25, 0.85)
		local turn, spin, late = ANG(r(0, 6), r(0, 6), r(0, 6)), r(-0.9, 0.9), r(0, 0.3)
		Fx.shape(i % 2 == 0 and "rockA" or "rockB", rgb(74, 68, 66):Lerp(C.deep, 0.18), d, function(part, u, t)
			local k = Fx.out(math.clamp((t - late) / (d * 0.6), 0, 1), 2)
			local out = math.clamp((u - 0.88) / 0.12, 0, 1)
			local q = at() + V(cos(a + t * 0.25) * far * (1 + out * 0.8), -s + (high + s) * k + 0.18 * sin(t * 2 + i) - out * out * high * 0.8, sin(a + t * 0.25) * far * (1 + out * 0.8))
			Fx.place(part, CF(q) * turn * ANG(t * spin, t * spin * 0.7, 0), s * math.min(1, k * 4) * (1 - out * 0.9))
		end, 0, Enum.Material.Slate)
	end
end

-- small lights that keep rising slowly
function Myth.embers(pos, size, C, n, o)
	o = o or {}
	Fx.emit("glow", CF(pos + V(0, 0.4, 0)), n, { box = V(size * 2, 0.4, size * 2), size = { 0, 0, 0.15, 0.32, 0.6, 0.2, 1, 0 }, life = { 1.2, 2.8 }, speed = { 1.5, 6 }, spread = Vector2.new(24, 24), color = { C.hot, C.odd, C.main }, bright = 3.5, le = 1, accel = V(0, 1.5, 0), drag = 0.5 })
end

-- ================================================================ breath: a river of light from a mouth to a point
-- b.set(from, to, wide, seen, t)   b.free()
function Myth.breath(C, gold)
	local outer, inner = Flow.make("lance", C, { thin = 0.2 }), Flow.make("lance", C, gold and { body = GOLD.line, line = rgb(255, 244, 206), thin = 0 } or { body = C.hot, line = C.hot, thin = 0 })
	local coil = Flow.make("lance", C, gold and GOLD or { thin = 0.25 })
	local b = {}
	function b.set(from, to, wide, seen, t)
		local way = to - from
		local long = way.Magnitude
		if long < 0.5 then seen = 0 way = Vector3.zAxis end
		local cf = CFrame.lookAt(to, to + way)
		local beat = 1 + 0.12 * sin(t * 31)
		outer.set(cf * ANG(0, 0, t * 9), V(wide * beat, wide * beat, long), seen * 0.85)
		coil.set(cf * CF(sin(t * 17) * wide * 0.2, cos(t * 17) * wide * 0.2, wide * 0.3) * ANG(0, 0, -t * 13), V(wide * 0.75, wide * 0.75, long * 0.95), seen * 0.8)
		inner.set(cf * CF(0, 0, wide * 0.2) * ANG(0, 0, t * 20), V(wide * 0.36, wide * 0.36, long), seen)
	end
	function b.free() outer.free() inner.free() coil.free() end
	return b
end

-- where something big lands: the seal is struck onto the air, lucky clouds roll out, embers rise
function Myth.mark(c, pos, size, C, d)
	local season = SEASON[C]
	local ground = Fx.floor(pos, c.char)
	Myth.seal(season, pos + V(0, size * 0.35, 0), size * 1.15, d or 0.85, { deep = 2, into = 0.09, leave = 0.4, turn = 70 })
	Myth.clouds(ground, size * 0.95, C, 1.5, 5)
	Myth.embers(ground, size * 0.7, C, 16)
	if season == "Winter" then Myth.lotus(ground, size * 0.6, C, 1.4, { seen = 0.55 }) end
	if season == "Fall" then Myth.stones(ground, size * 0.8, C, 1.3, 8) end
end

return Myth