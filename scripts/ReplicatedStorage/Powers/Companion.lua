-- The guardian's spirit. It circles the player: now low, now high, sometimes with a pass of its own, sometimes stopping to
-- show itself. It can't be bumped into or aimed at, turns to mist when it crosses in front of the camera,
-- and steps out of sight while its great self is out fighting.
local RunService = game:GetService("RunService")
local Config = require(script.Parent.Config)
local Fx = require(script.Parent.Fx)
local Beasts = require(script.Parent.Beasts)
local Sounds = require(script.Parent.Sounds)

local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, TAU = math.sin, math.cos, math.pi * 2
local Companion = {}

local function near(a, b, dt, speed) return a + (b - a) * (1 - math.exp(-dt * speed)) end
local function flat(a) return V(cos(a), 0, sin(a)) end

-- each one: step(b, w) every frame, returns where it is.
-- w: t, dt, mid (the player, a breath late), a (where on the circle), wide (how far out), front (0..1, crossing before the camera),
-- speed (0..1 of a run), proud (0..1, the support move is on), size, go (the way it is moving), pose and pass (0..1),
-- u (0..1 through that pose or pass), char
local STEP = {
	-- the dragon swims through the air in long waves; it passes in a tall loop, and rears its head to call
	Spring = function(b, w)
		local wide = w.wide
		local tall = 0.7 + 1.5 * w.pass + 0.5 * w.proud
		b.along(function(s)
			local a = s / Config.Companion.Wide.Spring
			local out = wide * (1 - 0.22 * w.pass * sin(a * 3))
			local over = math.max(0, flat(a):Dot(w.toEye)) ^ 2
			return w.mid + flat(a) * out + V(0, 1.5 + sin(a * 2 + 0.6) * tall + over * 3.6 + w.pose * 1.3, 0)
		end, w.a * Config.Companion.Wide.Spring, w.size, { t = w.t, open = 0.12 + 0.88 * w.pose, nod = 0.35 * w.pose * sin(w.u * 9), claw = w.pose })
		return b.head and b.head.Position or w.mid
	end,
	-- the bird glides on wide wings, rolls right over in a pass, and hovers with everything spread to show itself
	Summer = function(b, w)
		w.beat = (w.beat or 0) + w.dt * (0.75 + w.speed * 0.8 + w.proud * 0.6 + w.pose * 1.1 + w.pass)
		local p = w.mid + flat(w.a) * w.wide + V(0, 2.3 + sin(w.a * 2) * 0.7 + w.front * 3.4 + w.pose * 1.1 + w.pass * 2.2, 0)
		Beasts.fly(b, { t = w.t, beat = w.beat, power = 0.5 + 0.3 * w.pose, lift = 0.22 + 0.4 * w.pose, tuck = 0.08 + 0.2 * w.speed + 0.7 * w.pass, turn = 0.25 * (1 - w.pose), neck = -0.25 * w.pose, tail = 0.25 - 0.8 * w.pose, claws = -w.pose })
		local look = w.go:Lerp(-flat(w.a), w.pose * 0.75)
		b.place(CFrame.lookAt(p, p + look) * ANG(0.9 * w.pose, 0, 0.42 * (1 - w.pose) * (1 - w.speed * 0.6) + TAU * (w.pass > 0 and w.u or 0)), w.size)
		return p
	end,
	-- the tiger stalks around on its own feet, bounds up in a pass, and stops to rear and roar
	Fall = function(b, w)
		local spot = w.mid + flat(w.a) * w.wide
		if w.t > (w.look or 0) then -- the ground doesn't need checking every frame
			w.look = w.t + 0.08
			w.floor = Fx.floor(spot, w.char).Y
		end
		w.y = near(w.y or w.floor, w.floor, w.dt, 14)
		local leap = w.pass * sin(w.u * math.pi) * 3.6
		local quick = math.clamp((w.pace - 6) / 12, 0, 1)
		local walk = math.clamp(w.pace / 1.5, 0, 1) * (1 - quick) * (1 - w.pose)
		w.steps = ((w.steps or 0) + w.dt * w.pace / (w.size * (3.05 + 5.95 * quick))) % 1 -- the paws move as far as the ground does
		local p = V(spot.X, w.y + 2.5 * w.size + leap + math.abs(sin(w.steps * math.pi)) * 0.16 * quick, spot.Z)
		Beasts.prowl(b, { t = w.t * 0.6, run = w.steps, gallop = quick * (1 - w.pose), walk = walk, turn = sin(w.t * 0.5) * 0.35 * (1 - w.speed) * (1 - w.pose), rear = 0.42 * w.pose + 0.35 * w.pass * cos(w.u * math.pi), left = 0.7 * w.pose, right = 0.35 * w.pose, neck = 0.22 * w.proud - 0.1 * w.pose, roar = math.max(w.pose, 0.4 * w.proud * math.max(0, sin(w.t * 1.3))) })
		b.place(CFrame.lookAt(p, p + w.go:Lerp(flat(w.a), w.pose * 0.6)) * CF(0, w.pose * 0.5 * w.size, 0), w.size)
		return p
	end,
	-- the tortoise drifts as if in deep water; it draws in and spins like a wheel in a pass, and rises with the snake high to show itself
	Winter = function(b, w)
		local paddle = sin(w.t * (1.5 + 2 * w.speed))
		local p = w.mid + flat(w.a) * w.wide + V(0, 0.9 + sin(w.t * 1.1) * 0.3 + w.front * 3.8 + w.pose * 0.9 + w.pass * 1.2, 0)
		local tuck = math.min(1, w.pass * 1.4)
		Beasts.guard(b, { t = w.t, tuck = tuck, swim = 1 - 0.7 * w.pose, stomp = 0.4 * w.pose, rear = 0.32 * w.pose, neck = 0.12 + 0.05 * paddle + 0.25 * w.pose, open = w.pose, turn = sin(w.t * 0.45) * 0.3 * (1 - w.speed) * (1 - w.pose), snake = 0.75 + 0.25 * math.max(w.proud, w.pose), hiss = math.max(w.pose, 0.6 * w.proud * math.max(0, sin(w.t * 1.2))) })
		b.place(CFrame.lookAt(p, p + w.go:Lerp(flat(w.a), w.pose * 0.7)) * ANG(0.10 + 0.05 * paddle, (w.pass > 0 and Fx.out(w.u, 1.6) or 0) * TAU * 2, sin(w.t * 0.8) * 0.06 - 0.12), w.size)
		return p
	end,
}

-- returns { hide(seconds or true/false), proud(on), stop() }
function Companion.start(char, season, after)
	local api = {}
	function api.hide() end function api.proud() end function api.stop() end
	local root = char:FindFirstChild("HumanoidRootPart")
	local set = Config.Companion
	if not (set.On and root) then return api end
	local kind = Config.Beast[season]
	local b = kind == "Dragon" and Beasts.dragon(26) or Beasts.spawn(kind)
	b.fade(1)
	b.glow(1)
	local l = root.CFrame.LookVector
	local w = { t = 0, dt = 0, mid = root.Position, a = math.atan2(-l.Z, -l.X) - 0.8, wide = 1.2, front = 0, speed = 0, proud = 0, pose = 0, pass = 0, u = 0, pace = 0, size = set.Size[season], toEye = V(0, 0, 1), go = l, char = char }
	local seen, hidden, until_, ended, proud = 1, false, os.clock() + (after or 0), false, false
	local shown, entered = false, false
	local act, actAt, nextPose = nil, 0, w.t + Fx.r(3, 5) -- "pose" or "pass", and when it began
	local turned = w.a
	local was

	local running
	running = RunService.PreRender:Connect(function(dt)
		if not root.Parent then ended = true seen = 1 end
		dt = math.min(dt, 0.1)
		w.t += dt w.dt = dt
		local here = root.Position
		if (here - w.mid).Magnitude > 30 then w.mid = here w.y = nil end
		w.mid = V(near(w.mid.X, here.X, dt, 15), near(w.mid.Y, here.Y, dt, 9), near(w.mid.Z, here.Z, dt, 15))
		local v = root.AssemblyLinearVelocity
		w.speed = near(w.speed, math.clamp(V(v.X, 0, v.Z).Magnitude / 24, 0, 1), dt, 8)
		w.proud = near(w.proud, proud and 1 or 0, dt, 3)

		-- where the camera is, seen from the player: that part of the circle is crossed high and half gone
		local eye = workspace.CurrentCamera.CFrame.Position - here
		local level = V(eye.X, 0, eye.Z)
		if level.Magnitude > 0.5 then w.toEye = level.Unit end
		local side = flat(w.a):Dot(w.toEye)
		w.front = math.max(0, side) ^ 2

		-- now and then, while it is beside or behind the player, a pose; or a pass, which also looks good on the run
		if act then
			w.u = math.min(1, (w.t - actAt) / (act == "pose" and 1.7 or 1.2))
			if w.u >= 1 then act = nil nextPose = w.t + Fx.r(set.Pose[1], set.Pose[2]) w.pass = 0 end
		elseif w.t > nextPose and shown and math.abs(side) < 0.75 then
			act = (w.speed < 0.3 and Fx.r(0, 1) < 0.62) and "pose" or "pass"
			actAt, w.u = w.t, 0
			Sounds.season(season, act == "pose" and "presence" or "glide", w.mid, act == "pose" and 0.8 or 0.7)
		end
		w.pose = near(w.pose, act == "pose" and w.u < 0.82 and 1 or 0, dt, 7)
		w.pass = act == "pass" and Fx.hump(w.u, 0.2, 0.75) or 0

		w.a += dt * set.Turn[season] * (1 + 0.35 * w.proud + 0.5 * w.pass + 0.7 * w.front) * (1 - 0.93 * w.pose)
		w.wide = near(w.wide, set.Wide[season] * (1 - 0.12 * w.proud), dt, 2.2)
		if w.a - turned > math.pi then -- each half circle is heard, softly
			turned = w.a
			if shown and act == nil then Sounds.season(season, "glide", w.mid + flat(w.a) * w.wide, 0.25) end
		end
		-- the way it really moves: around the circle, and along with the player
		local spot = w.mid + flat(w.a) * w.wide
		if was then
			local d = (spot - was) / math.max(dt, 0.001)
			w.pace = near(w.pace, d.Magnitude, dt, 10)
			if d.Magnitude > 0.8 and d.Magnitude < 200 then
				local goal = w.go:Lerp(d.Unit, 1 - math.exp(-dt * 8))
				if goal.Magnitude > 0.1 then w.go = goal.Unit end
			end
		end
		was = spot

		local away = ended or hidden or os.clock() < until_
		-- in first person, or with the camera right up close, it would only be in the way
		if eye.Magnitude < 6 then away = true end
		seen = near(seen, away and 1.05 or -0.03, dt, away and 16 or 6)
		b.fade(math.max(seen, 0.6 * w.front))
		if seen < 0.99 or shown then
			local p = STEP[season](b, w)
			if not shown and seen < 0.9 then
				shown = true
				if not entered then entered = true Sounds.season(season, "presence", p, 0.9) end
			elseif seen > 0.99 then
				shown = false
			end
		elseif away then
			w.wide = 1.8 -- it comes back out of the player
		end
		if ended and seen > 0.98 then
			running:Disconnect()
			b.free()
		end
	end)

	function api.hide(how)
		if typeof(how) == "number" then until_ = math.max(until_, os.clock() + how) else hidden = how end
	end
	function api.proud(on)
		proud = on
		b.glow(on and 1.9 or 1)
	end
	function api.stop() ended = true end
	return api
end

return Companion
