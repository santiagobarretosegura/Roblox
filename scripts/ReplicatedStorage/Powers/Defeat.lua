-- Defeats. Whoever a power brings down gets that season's ending: the wind carries them off, fire takes them,
-- they turn to stone and break, or deep water closes over them. Works on players, practice dummies and bosses of any size;
-- anyone without the fifteen usual joints gets the effects without the body animation.
local Config = require(script.Parent.Config)
local K = require(script.Parent.Kit)
local Fx = require(script.Parent.Fx)
local Beasts = require(script.Parent.Beasts)
local Poser = require(script.Parent.Poser)
local Sounds = require(script.Parent.Sounds)

local V, CF, ANG = K.V, K.CF, K.ANG
local sin, cos = math.sin, math.cos
local Defeat = {}

-- d: root, char, floor, k (1 for someone player sized), take, gone (seconds), C
local LOOK = {}

-- the wind lifts them, the dragon winds up around them, and they scatter as petals
function LOOK.Spring(d)
	local C, k = d.C, d.k
	d.fill(C.hot, 0.25)
	K.updraft(d.floor, 7 * k, C, d.gone, 5 * k)
	K.petals(CF(d.floor), 16, 18 * k, { spread = Vector2.new(30, 180), accel = V(0, 5, 0) })
	d.at(d.take * 0.5, function()
		local span = d.gone - d.take * 0.5 + 0.45
		Beasts.show("Dragon", C, span, function(b, u, t)
			b.along(function(s)
				local a = s / (3 * k)
				return d.floor + V(cos(a) * 3 * k, s * 0.3, sin(a) * 3 * k)
			end, (2 + 38 * Fx.inn(u, 1.25)) * k, 0.4 * k, { t = t, open = 0.7 })
		end, { into = 0.15, leave = 0.3, links = 28 })
	end)
	d.at(d.gone, function()
		local p = d.root.Position + V(0, 2.4 * k, 0)
		K.flash(p, 6 * k, C, 0.12)
		K.burst("spikes", CF(p), 1.5 * k, 7 * k, C.hot, 0.24, { thin = 0.5, into = C.main })
		K.petals(CF(p), 70, 32 * k, { spread = K.ALL, accel = V(0, 6, 0) })
		K.streaks(CF(p), 26, 46 * k, C, { spread = Vector2.new(40, 180) })
		K.halo(p, 15 * k, C, 0.4)
		K.clouds(d.floor, 6, 3.4 * k, 7 * k, C, 1.1, { rise = 5, high = 1 })
		Fx.light(p, C.light, 26, 4, 0.5)
	end)
end

-- they burn to a bright shape, burst into feathers, and the vermilion bird rises out of them
function LOOK.Summer(d)
	local C, k = d.C, d.k
	d.fill(C.deep, 0)
	d.warm(C.hot, d.gone)
	for i = 0, 5 do
		d.at(d.take + (d.gone - d.take) * i / 6, function()
			K.flames(CF(d.floor + V(0, k, 0)), 5, 1.7 * k, 16 * k, C, { spread = Vector2.new(28, 180) })
			K.sparks(CF(d.root.Position), 6, 26 * k, C, { spread = K.ALL })
		end)
	end
	K.sprawl(d.floor, 7 * k, C, d.gone)
	d.at(d.gone, function()
		local p = d.root.Position
		K.flash(p, 8 * k, C, 0.13)
		K.boom(CF(p), 1, 8 * k, 4)
		K.burst("spikes", CF(p), 2 * k, 10 * k, C.hot, 0.26, { thin = 0.5, into = C.main })
		K.feathers(CF(p), 50, 34 * k, C)
		K.sparks(p, 40, 60 * k, C)
		K.halo(p, 19 * k, C, 0.42)
		K.geyser(d.floor, 13 * k, C, 0.8)
		Fx.light(p, C.light, 34, 6, 0.6)
		Fx.shake(p, 1.8)
		local base = CF(d.root.Position) * d.root.CFrame.Rotation
		Beasts.show("Phoenix", C, 1.15, function(b, u, t)
			local open = Fx.pop(math.clamp(t / 0.28, 0, 1))
			Beasts.fly(b, { t = t, beat = 0.25 + math.max(0, t - 0.3) * 2.2, power = 0.35 + 0.35 * open, lift = 0.15 + 0.4 * open, tuck = 1.3 * (1 - open), neck = -0.25, tail = -0.4, claws = -1 })
			b.place(base * CF(0, (-1 + 5 * Fx.out(u, 2) + 9 * u ^ 3) * k, 0) * ANG(0.95, 0, 0), (0.5 + 0.35 * open) * k)
		end, { into = 0.08, leave = 0.35, glow = 3 })
	end)
end

-- they turn to pale stone from the ground up, the tiger's claws cross, and only leaves and rubble are left
function LOOK.Fall(d)
	local C, k = d.C, d.k
	d.at(d.take * 0.3, function()
		d.stone(d.take + 0.25)
		K.dust(CF(d.floor + V(0, 0.4, 0)), 6, 2.4 * k, 8 * k, { spread = K.LOW })
		K.cracks(d.floor, 8 * k, C, d.gone + 0.6)
	end)
	d.at(d.gone - 0.2, function()
		local base = CF(d.root.Position) * d.root.CFrame.Rotation
		Beasts.show("Tiger", C, 0.62, function(b, u, t)
			local go = Fx.out(u, 2)
			Beasts.prowl(b, { t = t, rear = 0.35 - 0.3 * u, left = 1.2 - go * 0.9, right = 0.9 - go * 0.5, push = 0.8, roar = 1 })
			b.place(base * ANG(0, 1.2, 0) * CF(0, 1.6 * k, (5 - go * 9) * k), 0.8 * k)
		end, { into = 0.07, leave = 0.25 })
	end)
	d.at(d.gone, function()
		local p = d.root.Position
		local eye = workspace.CurrentCamera.CFrame.Position
		local face = CFrame.lookAt(p, V(eye.X, p.Y + 0.01, eye.Z))
		for s = -1, 1, 2 do K.arc(face * CF(0, 0, 3 * k) * ANG(0, 0, s * 0.8), 5.6 * k, C, 0.32, 0.9, -0.9, { claws = true, tall = 0.8 }) end
		K.flash(p, 6 * k, C, 0.12)
		for i = -1, 1 do K.rubble(p + V(0, i * 1.6 * k, 0), 7, 20 * k, 0.8 * k) end
		K.dust(CF(p), 12, 3.2 * k, 16 * k, { spread = K.ALL })
		K.leaves(CF(p), 44, 34 * k)
		K.sweep(d.floor, 15 * k, C, 0.4, 1)
		K.halo(p, 14 * k, C, 0.35)
		Fx.light(p, C.light, 24, 4, 0.45)
		Fx.shake(p, 1.8)
	end)
end

-- a whirlpool opens, the snake's water winds around them and the deep closes over their head
function LOOK.Winter(d)
	local C, k = d.C, d.k
	d.fill(C.deep, 0.35)
	for i = 0, 1 do
		K.shape("pool", K.WHITE, d.gone + 0.75, function(part, u, t)
			local s = (6.5 - i * 2.2) * k * Fx.out(math.min(1, t / 0.4), 2.5) * (1 - math.max(0, u - 0.8) * 4)
			Fx.place(part, CF(d.floor + V(0, 0.14 + i * 0.1, 0)) * ANG(0, t * (i == 0 and 5 or -8), 0), V(s, 3 * k, s))
		end, { hold = 9 })
	end
	K.foam(d.floor, 14 * k, 1.2)
	for i = 0, 2 do
		d.at(d.take + i * 0.22, function()
			K.crown(d.floor, (6 - i) * k, (2.5 + i * 1.3) * k, 0.8, { tr = 0.1 })
			K.drops(CF(d.floor + V(0, 1, 0)), 18, 34 * k, { spread = Vector2.new(35, 180) })
		end)
	end
	d.at(d.take, function()
		Beasts.show("Tortoise", C, d.gone - d.take + 0.3, function(b, u, t)
			local up = sin(math.min(1, u * 1.05) * math.pi)
			Beasts.guard(b, { t = t, rear = 0.3 * up, neck = 0.3, open = up, snake = 1, hiss = up, stomp = up })
			b.place(CF(d.floor) * d.root.CFrame.Rotation * CF(0, (-5 + 6.4 * up) * k, 4.6 * k), 0.85 * k)
		end, { into = 0.14, leave = 0.3 })
	end)
	d.at(d.gone, function()
		K.crown(d.floor, 6 * k, 7.5 * k, 0.8)
		K.splash(CF(d.floor + V(0, 1, 0)), 7, 4.4 * k, 20 * k, { spread = Vector2.new(24, 180) })
		K.drops(CF(d.floor + V(0, 1, 0)), 46, 58 * k, { spread = Vector2.new(24, 180) })
		K.mist(CF(d.floor + V(0, 0.6, 0)), 9, 3.6 * k, 14 * k, C, { spread = K.LOW })
		K.glitter(CF(d.floor + V(0, 3 * k, 0)), 22, 16 * k, C)
		K.foam(d.floor, 19 * k, 1.4)
		K.flash(d.floor + V(0, 2, 0), 5 * k, C, 0.12)
		Fx.light(d.floor + V(0, 3, 0), C.light, 24, 3, 0.5)
		Fx.shake(d.floor, 1.2)
	end)
end

local STONE = Color3.fromRGB(226, 214, 190)

function Defeat.play(char, season)
	local root = char:FindFirstChild("HumanoidRootPart")
	local C = Config.Colors[season]
	if not root or not C or char:GetAttribute("Falling") then return end
	char:SetAttribute("Falling", true)
	local marks = Poser.info("Death" .. season).marks
	local d = { root = root, char = char, C = C, take = marks.take or 0.4, gone = marks.gone or 1.5 }
	d.floor = Fx.floor(root.Position, char)
	d.k = math.clamp(char:GetExtentsSize().Y / 5.6, 0.7, 5)
	Poser.play(char, "Death" .. season, { fade = 0.07, stay = true })
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end

	local parts = {}
	for _, p in char:GetDescendants() do
		if (p:IsA("BasePart") or p:IsA("Decal")) and p.Transparency < 1 then parts[p] = p.Transparency end
	end
	function d.at(t, fn) task.delay(t, function() if root.Parent then fn() end end) end

	-- the body as one clear shape in the season's color
	local shape = Instance.new("Highlight")
	shape.DepthMode = Enum.HighlightDepthMode.Occluded
	shape.FillColor, shape.FillTransparency, shape.OutlineColor, shape.OutlineTransparency = C.main, 1, C.line, 0
	shape.Adornee, shape.Parent = char, Fx.folder
	local clear, warm, from = 1, nil, nil
	function d.fill(color, seen) from, clear = color, seen shape.FillColor = color end
	function d.warm(color) warm = color end
	function d.stone(over)
		local list = {}
		for p in parts do if p:IsA("BasePart") then table.insert(list, { p, p.Color }) end end
		from, clear, shape.FillColor = STONE, 0.12, STONE
		for _, x in list do
			x[1].Material = Enum.Material.Slate
			if x[1]:IsA("MeshPart") then x[1].TextureID = "" end
		end
		Fx.run(over, function(u) for _, x in list do if x[1].Parent then x[1].Color = x[2]:Lerp(STONE, u) end end end)
	end

	K.seal(d.floor, 6.5 * d.k, C, d.gone + 0.7, { spin = 0.6, hold = 6 })
	K.blot(d.floor, 11 * d.k, C, d.gone + 0.6)
	Sounds.season(season, "death", root.Position, 0.8 + 0.3 * d.k)
	d.at(d.gone, function() Sounds.season(season, "gone", root.Position, 0.8 + 0.3 * d.k) end)
	LOOK[season](d)

	local away = season == "Fall" and 0.06 or season == "Summer" and 0.12 or 0.35 -- stone and fire break all at once
	Fx.run(d.gone + away, function(_, t)
		local on = math.min(1, t / math.max(0.1, d.take))
		local left = math.clamp((t - d.gone) / away, 0, 1)
		shape.FillTransparency = math.max(1 - (1 - clear) * on, left)
		shape.OutlineTransparency = left
		if warm and from then shape.FillColor = from:Lerp(warm, math.clamp((t - d.take) / (d.gone - d.take), 0, 1) ^ 2) end
		if left > 0 then for p, was in parts do if p.Parent then p.Transparency = was + (1 - was) * left end end end
	end, function() shape:Destroy() end)
end

return Defeat
