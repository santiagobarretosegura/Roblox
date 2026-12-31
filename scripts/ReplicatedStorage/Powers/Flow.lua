-- Flowing spirit energy, drawn like Santiago's pictures: glass-like bodies with bright drawn edges, thin rings on the ground,
-- tongues of light around the feet and long silk winding upwards. Every shape is a see-through body plus its bright edges.
local Config = require(script.Parent.Config)
local Fx = require(script.Parent.Fx)

local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local r, sin, TAU = Fx.r, math.sin, math.pi * 2
local Flow = {}

local SEASON = {}
for name, C in Config.Colors do SEASON[C] = name end

-- a shape that stays until free(): p.set(cframe, scale, how much it shows 0..1)
function Flow.make(name, C, o)
	o = o or {}
	-- the glass is a shade deeper than the season's color and the edges are tinted, never plain white
	local gilt = not o.line and SEASON[C] == "Spring" and r(0, 1) < 0.4 and C.odd:Lerp(C.hot, 0.35) or nil -- soft gold runs through the jade
	local body, line = Fx.mesh(name, o.body or C.main:Lerp(C.deep, SEASON[C] == "Fall" and 0.65 or 0.4)), Fx.mesh(name .. "Line", o.line or gilt or C.hot:Lerp(C.main, SEASON[C] == "Fall" and 0.2 or 0.45))
	local p = { body = body, line = line }
	local thin, bright = math.max(o.thin or 0.1, 0.12), (o.bright or 0.05) + 0.18
	function p.set(cf, scale, seen)
		seen = math.clamp(seen, 0, 1)
		Fx.fade(body, 1 - (1 - thin) * seen)
		Fx.fade(line, 1 - (1 - bright) * seen)
		if seen <= 0 then return end
		Fx.place(body, cf, scale)
		Fx.place(line, cf, scale)
	end
	function p.free() Fx.free(body) Fx.free(line) end
	p.set(CF(0, -400, 0), 1, 0)
	return p
end

-- a shape that lives for d seconds. step(u, t) -> cframe, scale, seen
function Flow.show(name, C, d, step, o)
	local p = Flow.make(name, C, o)
	return Fx.run(d, function(u, t) p.set(step(u, t)) end, p.free)
end

local function where(x) return typeof(x) == "function" and x or function() return x end end
local function appear(u, a, c) return Fx.hump(u, a, c) ^ 0.8 end

-- thin rings of light spreading on the ground and staying there. Never more than three around one spot, or they pile up into a pool
local laid = {}
function Flow.rings(pos, size, C, d, o)
	o = o or {}
	local at, turn = where(pos), r(0, 6)
	local spot, now, near = at(), os.clock(), 0
	for i = #laid, 1, -1 do
		if laid[i][2] < now then table.remove(laid, i) elseif (laid[i][1] - spot).Magnitude < 6 then near += 1 end
	end
	if near >= 3 then return end
	table.insert(laid, { spot, now + d * 0.8 })
	Flow.show("rings", C, d, function(u, t)
		local k = Fx.out(math.min(1, t / (o.into or 0.3)), 3)
		local s = size * (0.35 + 0.65 * k) * (1 + 0.12 * u)
		return CF(at() + V(0, 0.16 + (o.lift or 0), 0)) * ANG(0, turn + t * (o.spin or 0.4), 0), V(s, s, s), math.min(1, t / 0.06) * (1 - Fx.inn(u, o.hold or 2.4)) * (o.seen or 1)
	end, { thin = 0.25 })
end

-- one round of tongues leaping up and dying down again. kind: "licks" or "shards"
function Flow.leap(pos, size, tall, C, d, o)
	o = o or {}
	local at, turn, way = where(pos), r(0, 6), r(0, 1) < 0.5 and -1 or 1
	local hard = o.kind == "shards"
	Flow.show(o.kind or "licks", C, d, function(u, t)
		local up = hard and (Fx.pop(math.min(1, t / 0.16)) * (1 - 0.6 * math.max(0, (u - 0.75) / 0.25) ^ 2)) or Fx.out(math.min(1, u * 1.5), 2.2) * (1 + 0.25 * u)
		local s = size * (hard and 1 or 0.72 + 0.4 * Fx.out(u, 2))
		return CF(at() - V(0, 0.1, 0)) * ANG(0, turn + (hard and 0 or way * u * 0.7), 0), V(s, math.max(0.03, tall * up), s), (hard and Fx.hump(u, 0.04, 0.6) or appear(u, 0.12, 0.35)) * (o.seen or 1)
	end, { thin = hard and 0.12 or 0.18 })
end

-- tongues that keep leaping for d seconds
function Flow.blaze(pos, size, tall, C, d, o)
	o = o or {}
	local next_ = 0
	return Fx.run(d, function(u, t)
		if t < next_ then return end
		next_ = t + (o.every or 0.17)
		local k = o.grow and Fx.lerp(o.grow, 1, u) or 1
		Flow.leap(pos, size * k * r(0.85, 1.1), tall * k * r(0.75, 1.15), C, r(0.5, 0.7), o)
	end)
end

-- silk of light winding up around someone (or something)
function Flow.swirl(pos, size, tall, C, d, o)
	o = o or {}
	local at, turn = where(pos), r(0, 6)
	local way = o.way or 1
	Flow.show("swirl", C, d, function(u, t)
		local k = Fx.out(math.min(1, u * 2), 2.2)
		local s = size * (o.close and Fx.lerp(1.5, 0.75, k) or 0.55 + 0.45 * k + 0.25 * u * u)
		return CF(at() + V(0, (o.rise or 0.12) * tall * u, 0)) * ANG(0, turn + way * (o.spin or 5) * (t + 0.35 * Fx.out(u, 2)), 0) * ANG(o.tilt or 0, 0, 0), V(s * way, tall * (0.25 + 0.75 * k), s), appear(u, 0.12, 0.55) * (o.seen or 1)
	end, { thin = o.thin or 0.12, body = o.body, line = o.line })
end

-- light standing up out of the ground
function Flow.pillar(pos, size, tall, C, d, o)
	o = o or {}
	local at, turn = where(pos), r(0, 6)
	for i = 0, 1 do
		Flow.show("shafts", C, d, function(u, t)
			local k = Fx.out(math.min(1, t / 0.22), 3)
			local s = size * (i == 0 and 1 or 0.6) * (0.5 + 0.5 * k) * (1 - 0.35 * u * u)
			return CF(at()) * ANG(0, turn + (i == 0 and 0.5 or -0.8) * t, 0), V(s, tall * k * (i == 0 and 1 or 1.25), s), Fx.hump(u, 0.05, 0.45) * (o.seen or 1)
		end, { thin = 0.2 })
	end
end

-- a huge flowing cut. cf looks where the blow goes; it sweeps from one angle to the other
function Flow.cut(cf, size, C, d, from, to, o)
	o = o or {}
	local way = to > from and -1 or 1 -- which side the sharp head is on
	for i = 1, o.double and 2 or 1 do
		local late, big = (i - 1) * 0.12, i == 1 and 1 or 0.78
		Flow.show("crescent", C, d * (1 + late), function(u)
			local go = Fx.out(math.clamp(u * 1.05 - late, 0, 1), 3)
			local s = size * big * (0.72 + 0.34 * go)
			return cf * ANG(0, 0, (i - 1) * 0.25) * ANG(0, Fx.lerp(from, to, go), 0), V(s * way, s * (o.tall or 1), s), appear(u, 0.06, 0.4)
		end, { thin = 0.05, bright = 0 })
	end
end

-- a flying spear of light: place it every frame with p.set(cf at its point, V(wide, wide, long), seen)
function Flow.lance(C) return Flow.make("lance", C, { thin = 0.05, bright = 0 }) end

-- where a blow lands: a star of spikes, a ring and tongues of light
function Flow.hit(pos, size, C, d, up)
	d = d or 0.34
	local cf = CF(pos) * (up and CFrame.identity or ANG(r(-0.6, 0.6), r(0, 6), r(-0.6, 0.6)))
	for i = 0, up and 0 or 1 do
		Flow.show("fan", C, d, function(u)
			local s = size * (0.3 + 0.7 * Fx.out(u, 4))
			return cf * ANG(i * math.pi, 0, 0), V(s * (1 - 0.4 * u), s, s * (1 - 0.4 * u)), 1 - Fx.inn(u, 1.7)
		end, { thin = 0.1, bright = 0 })
	end
end

-- everything around the feet in one: rings, pool of light, tongues (crystals too for Spring and Winter)
function Flow.stand(pos, size, tall, C, d, o)
	o = o or {}
	local name = SEASON[C]
	Flow.rings(pos, size * 1.7, C, d + 0.4, { hold = 5 })
	Flow.blaze(pos, size, tall, C, d, { grow = o.grow, every = 0.2 })
	if not o.soft and (name == "Winter" or name == "Spring") then Flow.leap(pos, size * 1.15, tall * 1.1, C, d, { kind = "shards" }) end
	if o.shafts ~= false then Flow.pillar(pos, size * 0.75, tall * 5, C, d) end
end

return Flow
