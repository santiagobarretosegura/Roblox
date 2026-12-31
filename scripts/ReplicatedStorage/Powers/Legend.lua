-- The three great moments: the ultimate move of each season, the player's own fall, and the pose after a win.
-- The guardian is the star of all three. Damage and times are in Config.Ultimate; the body poses come from Blender.
local Config = require(script.Parent.Config)
local Poser = require(script.Parent.Poser)
local Fx = require(script.Parent.Fx)
local Beasts = require(script.Parent.Beasts)
local K = require(script.Parent.Kit)
local Sounds = require(script.Parent.Sounds)
local Flow = K.Flow

local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, clamp, max, min = math.sin, math.cos, math.clamp, math.max, math.min
local at = K.at
local Legend = {}

-- the guardian rising out of the ground behind someone, looking over them.
-- where(t): the ground under them, facing the way they face. k: size (1 = as big as in the transformation)
function Legend.guardian(season, C, d, where, k, o)
	o = o or {}
	local rise, sink = o.rise or 0.6, o.leave or 0.45
	local show = { into = o.into or 0.25, leave = sink, tr = o.tr, glow = o.glow }
	local function parts(t)
		local up = Fx.out(min(1, t / rise), 2.4)
		local roar = o.calm and 0.12 or clamp((t - rise * 0.6) / 0.2, 0, 1) * clamp((d - sink - t) / 0.25, 0, 1)
		return up, roar, (o.drift or 0) * t
	end
	if season == "Spring" then
		-- a coil behind them that opens into a tall S, the head coming back over them
		local pts = {}
		for i = 0, 44 do
			local v = i / 44
			local a = v * 1.2 * 6.283 + 0.4
			table.insert(pts, V(cos(a) * 5 * (1 - 0.3 * v), -6 + 15 * v ^ 1.1, 5 + sin(a) * 4 * (1 - 0.3 * v)) * k)
		end
		local top = pts[#pts]
		local lead, last = (top - pts[#pts - 1]).Unit, V(0, 11.5, -2.5) * k
		for i = 1, 22 do
			local u, v = i / 22, 1 - i / 22
			table.insert(pts, top * v ^ 3 + (top + (lead * 6 + V(0, 3, 0)) * k) * 3 * v * v * u + (last + V(0, 3.5, 6) * k) * 3 * v * u * u + last * u ^ 3)
		end
		local path, long = K.track(pts)
		return Beasts.show("Dragon", C, d, function(b, u, t)
			local up, roar, drift = parts(t)
			local base = where(t)
			b.along(function(q) return base * (path(q) + V(sin(t * 1.9 - q * 0.25) * 0.25, drift + sin(t * 2.6 - q * 0.22) * 0.3, 0)) end, Fx.lerp(3, long, up), 0.85 * k, { t = t, open = 0.12 + roar, claw = roar, nod = o.calm and 0.25 or 0 })
		end, show)
	end
	if season == "Winter" then -- the great snake winds round the tortoise and looks over its shell
		local spot = where(0).Position
		require(script.Parent.Winter).serpent(C, d, function() return spot end, { a0 = 0.4, girth = 0.8 * k, turn = 7 * k, climb = 0.16, into = show.into, leave = sink, glow = o.glow,
			wide = function() return 6.2 * k end,
			high = function(t) local up, _, drift = parts(t) spot = (where(t) * CF(0, 0, 8.4 * k)).Position return (-4 + up * 12) * k + drift end,
			rear = function(t) return 3 * k * parts(t) end, open = function(t) local _, roar = parts(t) return 0.1 + 0.9 * math.min(1, roar) end })
	end
	return Beasts.show(Config.Beast[season], C, d, function(b, u, t)
		local up, roar, drift = parts(t)
		local base = where(t) * CF(0, drift, 0)
		if season == "Summer" then
			local open = Fx.pop(clamp((t - 0.05) / (rise * 0.8), 0, 1))
			Beasts.fly(b, { t = t, beat = 0.25 + max(0, t - rise) * 0.8, power = 0.25 + open * 0.35, lift = 0.1 + open * 0.5, tuck = 1.35 * (1 - open), neck = o.calm and 0.2 or -0.2, head = o.calm and 0.3 or -0.25, tail = -0.45, claws = -1.3 })
			b.place(base * CF(0, (-3 + up * 12) * k + sin(t * 2.4) * 0.25, 5 * k) * ANG(0.98, 0, 0), 1.6 * k)
		elseif season == "Fall" then
			Beasts.prowl(b, { t = t, rear = (o.calm and 0.2 or 0.45) * up, left = 0.7 * up + sin(t * 4) * 0.06, right = 0.4 * up, roar = roar, neck = o.calm and 0.2 or -0.12 * up, turn = 0.1 })
			b.place(base * CF(0.6 * k, (-1 + up * 8.4) * k, 6.4 * k), 1.8 * k)
		else
			Beasts.guard(b, { t = t, rear = 0.28 * up, stomp = 0.5 * up, neck = 0.3 * up, open = roar, snake = up, hiss = roar })
			b.place(base * CF(0, (-5 + up * 12) * k, 8.4 * k), 1.6 * k)
		end
	end, show)
end

-- ground under someone, facing their way
local function under(root, char)
	local floor = Fx.floor(root.Position, char)
	return CF(floor) * CFrame.lookAt(Vector3.zero, V(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)).Rotation, floor
end

-- one of the last blows: everything the season has, at one spot
local function crash(c, C, p, size, last)
	K.flash(p + V(0, 2, 0), size * (last and 0.85 or 0.5), C, 0.14)
	Flow.hit(p + V(0, 0.4, 0), math.min(size, 13) * (last and 0.9 or 0.65), C, last and 0.55 or 0.35, true)
	Flow.rings(p, size * (last and 1.7 or 1.2), C, last and 1.5 or 0.8, { into = 0.45, hold = 1.6 })
	Fx.light(p + V(0, 4, 0), C.light, size * 2.2, last and 5 or 3, last and 0.9 or 0.4)
	Fx.shake(p, last and 2.4 or 1.4)
	if last then
		K.blot(p, size * 1.8, C, 1.4)
		K.clouds(p, 12, 4.4, size * 1.3, C, 1.5)
		K.Myth.mark(c, p + V(0, 3, 0), size, C, 1.2)
		Flow.pillar(p, size * 0.32, 46, C, 0.9, { seen = 0.55 })
	end
	if c.mine then Fx.punch(last and 10 or 5) end
end

local ULT = {}

-- Azure Ascension: the dragon winds up out of the ground around the player, turns over in the sky and falls on the target
function ULT.Spring(c, C, m, base, floor, p, s)
	at(c, m.gather, function()
		local flat = V(p.X - floor.X, 0, p.Z - floor.Z)
		local look = flat.Magnitude > 1 and flat.Unit or base.LookVector
		local side = look:Cross(Vector3.yAxis)
		local up = {}
		for i = 0, 64 do
			local v = i / 64
			local a = v * 2.1 * 6.283
			table.insert(up, floor + (look * -cos(a) + side * sin(a)) * (6.6 - 2 * v) + V(0, -6 + 27 * v ^ 1.15, 0))
		end
		local top = up[#up]
		local lead = (top - up[#up - 1]).Unit
		local fall = table.clone(up)
		for i = 1, 26 do
			local u, v = i / 26, 1 - i / 26
			table.insert(fall, top * v ^ 3 + (top + lead * 9 + V(0, 9, 0)) * 3 * v * v * u + (p - look * 4 + V(0, 20, 0)) * 3 * v * u * u + (p + V(0, 1.6, 0)) * u ^ 3)
		end
		local all = table.clone(fall)
		for i = 1, 40 do -- and away again, round the target and up
			local v = i / 40
			local a = v * 1.3 * 6.283
			table.insert(all, p + (look * sin(a) + side * (1 - cos(a))) * 5.5 + V(0, 1.6 + 20 * v * v, 0))
		end
		local _, l1 = K.track(up)
		local _, l2 = K.track(fall)
		local path, l3 = K.track(all)
		local t1, t2, d = m.strike - m.gather - 0.1, s.Hits[1] - m.gather, s.Length - m.gather + 0.25
		Beasts.show("Dragon", C, d, function(b, u, t)
			local q = t < t1 and Fx.lerp(2, l1, (t / t1) ^ 0.9) or t < t2 and Fx.lerp(l1, l2, Fx.inn((t - t1) / (t2 - t1), 1.5)) or Fx.lerp(l2, l3 + 6, Fx.out(min(1, (t - t2) / (d - t2)), 1.4))
			b.along(function(x) return path(x) + V(0, sin(t * 2.6 - x * 0.22) * 0.3, 0) end, q, 1.25, { t = t, open = t > t1 - 0.3 and 1 or 0.25, claw = t > t1 and 1 or 0.2 })
		end, { into = 0.25, leave = 0.5 })
	end)
	for i, t in s.Hits do
		at(c, t, function()
			K.updraft(p, 9 + i * 3, C, 0.8, 5)
			K.petals(CF(p + V(0, 1, 0)), 22, 34 + i * 6)
			K.streaks(CF(p), 16, 60, C, { spread = Vector2.new(50, 50) })
			Flow.leap(p, s.Radius * 0.55, 4 + i, C, 0.9, { kind = "shards" })
		end)
	end
end

-- Phoenix Rebirth: the great bird opens behind the player, dives on the target, and rises again out of its own fire
function ULT.Summer(c, C, m, base, floor, p, s)
	at(c, m.gather, function()
		local t1, t2 = m.strike - m.gather, s.Hits[1] - m.gather
		local from = base * CF(0, 13.5, 5)
		Beasts.show("Phoenix", C, t2 + 0.08, function(b, u, t)
			if t < t1 then
				local up = Fx.out(min(1, t / 0.9), 2.2)
				local open = Fx.pop(clamp((t - 0.25) / 0.6, 0, 1))
				Beasts.fly(b, { t = t, beat = 0.25 + max(0, t - 0.8) * 1.1, power = 0.25 + 0.45 * open, lift = 0.1 + 0.55 * open, tuck = 1.35 * (1 - open), neck = -0.2, head = -0.25, tail = -0.45, claws = -1.3 })
				b.place(from * CF(0, -18 * (1 - up), 0) * ANG(0.98, 0, 0), 1.7)
			else
				local k = Fx.inn((t - t1) / (t2 - t1), 1.3)
				local q = from.Position:Lerp(p + V(0, 2, 0), k) + V(0, sin(min(1, k) * math.pi) * 3, 0)
				Beasts.fly(b, { t = t, beat = 0.3, power = 0.2, lift = 0.35, tuck = 0.4 + 0.8 * k, claws = 1.2 * k })
				b.place(from.Rotation:Lerp(CFrame.lookAt(from.Position, p + V(0, 2, 0)).Rotation, min(1, k * 3)) * ANG(0.98 * (1 - min(1, k * 3)), 0, 0) + q, 1.7)
			end
		end, { into = 0.25, leave = 0.1, glow = 2.2 })
		for i = 1, 5 do at(c, i * 0.24, function() K.feathers(CF(floor + K.around(i, 5) * 6), 4, 12, C, { accel = V(0, 10, 0) }) end) end
	end)
	at(c, s.Hits[1], function()
		Flow.blaze(p, s.Radius * 0.6, 7, C, s.Hits[#s.Hits] - s.Hits[1] + 0.3)
		K.sprawl(p, s.Radius, C, 1.2)
	end)
	for i, t in s.Hits do
		at(c, t, function()
			K.geyser(p, 8 + i * 4, C, 0.8)
			K.boom(CF(p + V(0, 2, 0)), 2, 4 + i, 16)
			K.sparks(CF(p + V(0, 1, 0)), 26, 60, C, { spread = Vector2.new(60, 180) })
		end)
	end
	at(c, s.Hits[#s.Hits], function() -- reborn
		K.feathers(CF(p + V(0, 3, 0)), 40, 44, C)
		local face = CF(p) * base.Rotation
		Beasts.show("Phoenix", C, 1, function(b, u, t)
			local open = Fx.pop(clamp(t / 0.3, 0, 1))
			Beasts.fly(b, { t = t, beat = 0.25 + t * 1.5, power = 0.4 + 0.3 * open, lift = 0.2 + 0.4 * open, tuck = 1.2 * (1 - open), neck = -0.25, tail = -0.4, claws = -1 })
			b.place(face * CF(0, 1 + 9 * Fx.out(u, 2) + 12 * u ^ 3, 0) * ANG(0.95, 0, 0), 1.2 + 0.4 * open)
		end, { into = 0.08, leave = 0.4, glow = 2.4 })
	end)
end

-- Thousand Claw Strike: the tiger stands over the player and every swing of the arms is a swing of its paws
function ULT.Fall(c, C, m, base, floor, p, s)
	local n = #s.Hits
	local face = CF(floor + V(0, 3.4, 0)) * base.Rotation
	at(c, m.gather, function()
		local t0, last, d = m.gather, s.Hits[n], s.Length - m.gather
		for side = -1, 1 do -- one stands over the player, one on each side
		local lag = side == 0 and 0 or 0.12 + 0.05 * side
		Beasts.show("Tiger", C, d, function(b, u, t)
			t = max(0, t - lag * max(0, 1 - t)) -- the two at the sides come up a moment later
			local now = t + t0
			local up = Fx.out(min(1, t / 0.6), 2.4)
			local left, right = 0.5, 0.5
			for i = 1, n - 1 do -- a paw is high just before its hit and low just after
				local x = now - s.Hits[i]
				local swing = x < 0 and clamp(1 + x / 0.24, 0, 1) or max(0, 1 - x / 0.12) * 0.8 - clamp(1 - x / 0.3, 0, 1) * 0.5
				if (i + side) % 2 == 1 then right += swing * 0.8 else left += swing * 0.8 end
			end
			local jump = clamp((now - (last - 0.42)) / 0.42, 0, 1)
			local after = max(0, now - last)
			local far = V(p.X - floor.X, 0, p.Z - floor.Z).Magnitude
			Beasts.prowl(b, { t = t, rear = (0.42 + 0.25 * sin(jump * math.pi)) * up * (jump >= 1 and max(0, 1 - after / 0.12) or 1), left = left + jump * (jump < 1 and 0.6 or 0), right = right + jump * (jump < 1 and 0.6 or 0), push = sin(jump * math.pi) * 0.8, roar = (now > s.Hits[1] - 0.5) and 1 or 0.2, neck = -0.1 })
			local z = Fx.lerp(6, -far + 2, jump)
			if side == 0 then
				b.place(base * CF(0.4, Fx.lerp(-2, 7.6, up) + sin(jump * math.pi) * 5 - jump * 3.4, z), 1.85)
			else
				b.place(base * CF(side * Fx.lerp(9.5, 5, jump), Fx.lerp(-3, 4.6, up) + sin(jump * math.pi) * 4 - jump * 1.6, z - 1) * ANG(0, -side * 0.5 * (1 - 1.6 * jump), 0), 1.35)
			end
		end, { into = 0.25, leave = 0.45 })
		end
	end)
	for i, t in s.Hits do
		if i < n then
			local way = i % 2 == 1 and 1 or -1
			at(c, t - 0.05, function()
				K.arc(face * CF(0, 0.5, -2) * ANG(0, 0, way * (i > 2 and -0.6 or 0.5)), 11, C, 0.36, way * 1.2, way * -0.9, { claws = true, tall = 1.2 })
				K.leaves(face * CF(0, 0, -6), 9, 30)
				K.dust(CF(p + V(0, 0.4, 0)), 4, 2.4, 14, { spread = K.LOW })
			end)
		else
			at(c, t, function()
				K.cracks(p, s.Radius * 1.7, C, 2.6)
				Flow.leap(p, s.Radius * 0.8, 7, C, 1.5, { kind = "shards" })
				K.rubble(p + V(0, 1, 0), 14, 36, 1.3)
				K.leaves(CF(p + V(0, 2, 0)), 40, 44)
			end)
		end
	end
end

-- Eternal Serpent: a dome of shell light, then the sea goes out from the player in three rings and closes again
function ULT.Winter(c, C, m, base, floor, p, s)
	at(c, m.gather, function()
		Legend.guardian("Winter", C, s.Length - m.gather, function() return base end, 1.15, { rise = 1.1, leave = 0.5 })
		-- two great snakes circle the player, heads high, and strike outwards with every ring of water
		local t0 = m.gather
		local function reach(t)
			local w = Fx.lerp(9, 7, min(1, t / 1))
			for i, hit in s.Hits do w += (s.Radius * (0.36 + 0.17 * i) - (i == 1 and 7 or s.Radius * (0.19 + 0.17 * i))) * Fx.out(clamp((t + t0 - hit + 0.1) / 0.28, 0, 1), 2) end
			return w
		end
		for k = 0, 1 do
			require(script.Parent.Winter).serpent(C, s.Length - m.gather + 0.1, function() return floor end, { low = true, a0 = k * math.pi + 0.6, girth = k == 0 and 1.35 or 1.1, into = 0.3, leave = 0.5,
				turn = function(t) return t + t0 > s.Hits[1] - 0.1 and 46 or 20 end, wide = reach,
				high = function(t) return Fx.lerp(-3, 1.8 + k * 1.6, Fx.out(min(1, t / 0.8), 2)) end,
				rear = function(t) return 7.5 * Fx.out(clamp((t - 0.3) / 0.7, 0, 1), 2) * (1 - 0.75 * clamp((t + t0 - s.Hits[1] + 0.25) / 0.25, 0, 1)) end,
				open = function(t) return clamp((t + t0 - m.strike + 0.4) / 0.3, 0.15, 1) end })
		end
		for i = 1, 3 do at(c, i * 0.36, function() Flow.swirl(floor, 9 - i * 1.4, 4 + i * 2, C, 1, { close = true, spin = 3 }) end) end
	end)
	at(c, m.strike - 0.5, function()
		K.shape("hexShell", C.main, s.Length - m.strike + 0.2, function(part, u, t)
			Fx.place(part, CF(floor + V(0, 2, 0)) * ANG(0, t * 0.5, 0), 5 + (s.Radius * 0.6 - 5) * Fx.out(min(1, t / 0.6), 3))
		end, { hold = 3, into = C.odd })
	end)
	for i, t in s.Hits do
		at(c, t, function()
			local reach = s.Radius * (0.5 + 0.17 * i)
			K.crown(floor, reach, 3 + i * 1.4, 0.9)
			Flow.swirl(floor, reach * 1.1, 5 + i, C, 1.1, { spin = 4, way = i % 2 == 0 and -1 or 1 })
			K.foam(floor, reach * 2, 1.2)
			K.drops(CF(floor + V(0, 1, 0)), 26, 50, { spread = Vector2.new(70, 180) })
			if i == #s.Hits then
				Flow.leap(floor, s.Radius * 0.55, 5.5, C, 0.8, { kind = "shards" })
				K.glitter(floor + V(0, 4, 0), 34, 30, C)
			end
		end)
	end
end

-- far: how far ahead it lands
function Legend.ultimate(c, far, aura)
	local s, C = Config.Ultimate[c.power], Config.Colors[c.power]
	local m = Poser.info(c.power .. "Ultimate").marks
	local base, floor = under(c.root, c.char)
	local p = Fx.floor(c.root.Position + V(c.dir.X, 0, c.dir.Z).Unit * far + V(0, 3, 0), c.char)
	local span = m.strike - m.gather
	Sounds.season(c.power, "gather", c.root.Position, 1.2)
	at(c, m.gather, function()
		Sounds.season(c.power, "ultimate", c.root.Position, 1.4)
		Flow.rings(floor, 9, C, span + 0.6, { hold = 8, into = 0.7 })
		Flow.blaze(floor, 4, 5.5, C, span, { grow = 0.3 })
		Flow.pillar(floor, 3, 26, C, span, { seen = 0.3 })
		if far > 6 then Flow.rings(p, s.Radius * 0.9, C, span + 0.3, { hold = 9, into = 0.8, seen = 0.6 }) end -- a warning where it will land
		local Myth = K.Myth
		Myth.behind(c.power, c.root, 12, max(0.7, span * 0.55), { high = 2.8, into = 0.3, leave = 0.35 })
		Myth.talismans(c.power, floor + V(0, 3, 0), C, span, 6, { far = 5, high = 3 })
		Myth.clouds(floor, 10, C, span + 0.8, 6)
		Myth.stones(floor, 7, C, span + 0.3, c.power == "Fall" and 14 or 8)
		if c.power == "Winter" then Myth.lotus(floor, 6, C, s.Length - m.gather, { into = 0.9, seen = 0.5 }) end
		Myth.embers(floor, 8, C, 24)
		local chest = Fx.point(c.root)
		K.pull(chest, C, max(0.2, span - 0.15))
		Fx.light(chest, C.light, 20, 1.6, span + 0.4)
		task.delay(span + 2, chest.Destroy, chest)
		if aura then Fx.run(span, function(u) aura.level = 1 + 0.9 * u end, function() Fx.run(1, function(u) aura.level = Fx.lerp(1.9, c.char:GetAttribute("Buff") and 1.35 or 1, u) end) end) end
	end)
	ULT[c.power](c, C, m, base, floor, p, s)
	for i, t in s.Hits do
		at(c, t, function()
			local last = i == #s.Hits
			Sounds.season(c.power, last and "finish" or "impact", p, last and 1.7 or 1.1, last and 0.85 or 0.9 + i * 0.06)
			crash(c, C, p, s.Radius, last)
		end)
	end
end

-- ================================================================ the player's own fall
local DUST = {
	Spring = function(p, C) K.petals(CF(p), 8, 9, { spread = K.ALL, accel = V(0, 5, 0) }) end,
	Summer = function(p, C) K.feathers(CF(p), 5, 8, C, { accel = V(0, 6, 0) }) K.sparks(CF(p), 6, 12, C) end,
	Fall = function(p, C) K.leaves(CF(p), 7, 9, { accel = V(0, 4, 0) }) end,
	Winter = function(p, C) K.glitter(CF(p), 9, 7, C, { accel = V(0, 5, 0) }) end,
}

-- they go down in their own way, and the guardian lifts out of them, looks down once and is gone
function Legend.fell(char, season)
	local root, C = char:FindFirstChild("HumanoidRootPart"), Config.Colors[season]
	if not root or not C or char:GetAttribute("Falling") then return end
	char:SetAttribute("Falling", true)
	local m = Poser.info(season .. "Fell").marks
	Poser.play(char, season .. "Fell", { fade = 0.08, stay = true })
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
	local base, floor = under(root, char)
	Sounds.season(season, "death", root.Position, 1.1, 0.9)
	local shape = Instance.new("Highlight")
	shape.DepthMode = Enum.HighlightDepthMode.Occluded
	shape.FillColor, shape.OutlineColor, shape.FillTransparency, shape.Adornee, shape.Parent = C.deep, C.line, 1, char, Fx.folder
	Fx.run(m.gone + 0.6, function(u, t) -- the light leaves the body with the guardian
		local out = clamp((t - m.rise) / (m.gone - m.rise), 0, 1)
		shape.FillTransparency = 1 - 0.35 * min(1, t / 0.6) * (1 - out)
		shape.OutlineTransparency = out
	end, function() shape:Destroy() end)
	Flow.rings(floor, 6, C, m.gone + 0.6, { into = 0.9, hold = 3 })
	Flow.pillar(floor, 2.2, 24, C, m.gone, { seen = 0.35 })
	task.delay(m.down, function()
		if not root.Parent then return end
		K.clouds(floor, 7, 3, 5, C, 1.4)
		Flow.leap(floor, 3.4, 2, C, 0.8)
	end)
	task.delay(m.rise, function()
		if not root.Parent then return end
		Sounds.season(season, "gone", root.Position, 1, 0.85)
		Legend.guardian(season, C, m.gone - m.rise + 0.5, function() return base end, 0.85, { rise = 0.9, leave = 0.9, into = 0.5, tr = 0.12, glow = 2, calm = true, drift = 0.9 })
		Flow.swirl(floor, 3.6, 8, C, 1.8, { spin = 2, rise = 0.5, seen = 0.4 })
		K.Myth.clouds(floor, 7, C, 2.2, 6)
		K.Myth.embers(floor, 4, C, 22)
		if season == "Winter" then K.Myth.lotus(floor, 4.2, C, 2) end
	end)
	for i = 0, 5 do task.delay(m.rise + i * 0.3, function() if root.Parent then DUST[season](floor + V(0, 1 + i * 0.6, 0), C) end end) end
end

-- ================================================================ after a win
function Legend.victory(c)
	local C = Config.Colors[c.power]
	local _, floor = under(c.root, c.char)
	Sounds.season(c.power, "won", c.root.Position, 1)
	Flow.rings(floor, 7, C, 1.6, { hold = 3 })
	Flow.pillar(floor, 2.2, 20, C, 1.1, { seen = 0.35 })
	Flow.leap(floor, 3.6, 2.4, C, 0.8)
	K.Myth.clouds(floor, 8, C, 1.9, 6)
	K.Myth.embers(floor, 6, C, 24)
	if c.power == "Winter" then K.Myth.lotus(floor, 4.5, C, 1.7) end
	DUST[c.power](floor + V(0, 2, 0), C)
	local was
	Legend.guardian(c.power, C, 1.7, function()
		if c.root.Parent then was = under(c.root, c.char) end
		return was
	end, 0.8, { rise = 0.4, leave = 0.4, into = 0.16, glow = 2 })
end

return Legend
