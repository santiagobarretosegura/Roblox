-- Drawing tools for the effects: Blender shapes, particle pictures, lights, camera shake.
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Assets = script.Parent.Assets
local Fx = {}

local folder = Instance.new("Folder")
folder.Name = "PowerEffects"
folder.Parent = workspace
Fx.folder = folder

local rng = Random.new()
function Fx.r(a, b) return rng:NextNumber(a, b) end

-- ---------------------------------------------------------------- things that change every frame
local running = {}

-- calls step(0..1, seconds, dt) every frame for `duration` seconds, then finish()
function Fx.run(duration, step, finish)
	local job = { t = 0, d = duration, step = step, finish = finish }
	running[job] = true
	step(0, 0, 0)
	return function()
		if running[job] then
			running[job] = nil
			if finish then finish() end
		end
	end
end

RunService.PreRender:Connect(function(dt)
	for job in running do
		job.t += dt
		local over = job.t >= job.d
		local ok, err = pcall(job.step, over and 1 or job.t / job.d, job.t, dt)
		if not ok then warn("Power effect:", err) end
		if over or not ok then
			running[job] = nil
			if job.finish then job.finish() end
		end
	end
end)

function Fx.out(u, p) return 1 - (1 - u) ^ (p or 3) end
function Fx.inn(u, p) return u ^ (p or 2) end
function Fx.lerp(a, b, u) return a + (b - a) * u end
-- rises a -> b, holds, falls c -> 1 (all 0..1)
function Fx.hump(u, a, c)
	if u < a then return u / a end
	if u > c then return math.max(0, 1 - (u - c) / (1 - c)) end
	return 1
end
function Fx.pop(u) -- quick grow with a little overshoot
	local s = 1.70158
	u -= 1
	return u * u * ((s + 1) * u + s) + 1
end

-- ---------------------------------------------------------------- shapes
local pools = {}
local SMOOTH = Enum.Material.SmoothPlastic
local MATERIALS = { silk = SMOOTH, ice = SMOOTH, water = SMOOTH, stone = SMOOTH, runeFire = SMOOTH, runeIce = SMOOTH, ink = SMOOTH, cloud = SMOOTH, sealSpring = SMOOTH, sealSummer = SMOOTH, sealFall = SMOOTH, sealWinter = SMOOTH, scrollSpring = SMOOTH, scrollSummer = SMOOTH, scrollFall = SMOOTH, scrollWinter = SMOOTH, rock = Enum.Material.Slate }

-- mesh(name, color, transparency, material) -> part ; move it with Fx.place(part, cframe, scale)
function Fx.mesh(name, color, transparency, material)
	local pool = pools[name]
	local part = pool and table.remove(pool)
	if not part then
		local source = Assets.Meshes:FindFirstChild(name)
		if source then
			part = source:Clone()
		else
			part = Instance.new("Part") -- not built yet (the first seconds after joining): works, but nothing shows
			part.Size = Vector3.one
			part:SetAttribute("Missing", true)
		end
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part:SetAttribute("Full", part.Size)
		part.Name = name
	end
	part.Material = material or MATERIALS[part:GetAttribute("Look")] or Enum.Material.Neon
	Fx.tint(part, color or Color3.new(1, 1, 1))
	Fx.fade(part, transparency or 0)
	part.CFrame = CFrame.new(0, -400, 0)
	part.Parent = folder
	return part
end

-- soft edges only draw while a shape is a tiny bit see-through
function Fx.fade(part, transparency)
	if part:GetAttribute("Missing") then part.Transparency = 1 return end
	local look = part:GetAttribute("Look")
	part.Transparency = (look == nil or look == "ice" or look == "rock" or look == "stone" or look == "shell") and transparency or math.max(transparency, 0.02)
end

-- silk and circles carry their color on their picture; everything else on the part
function Fx.tint(part, color)
	part.Color = color
	local dress = part:FindFirstChild("Dress")
	if dress and part:GetAttribute("Look") ~= "ice" then dress.Color, dress.EmissiveTint = color, color end
end

function Fx.glow(part, strength)
	local dress = part:FindFirstChild("Dress")
	if dress then dress.EmissiveStrength = strength end
end

function Fx.place(part, cf, scale)
	if typeof(scale) == "number" then scale = Vector3.one * scale end
	local s = Vector3.new(math.max(scale.X, 0.002), math.max(scale.Y, 0.002), math.max(scale.Z, 0.002))
	part.Size = part:GetAttribute("Full") * s
	local off = part:GetAttribute("Off")
	part.CFrame = off and cf * CFrame.new(off * s) or cf
end

function Fx.free(part)
	if not part.Parent then return end
	if part:GetAttribute("Missing") then part:Destroy() return end
	for _, c in part:GetChildren() do if c.Name ~= "Dress" then c:Destroy() end end
	part.Parent = nil
	local pool = pools[part.Name] or {}
	pools[part.Name] = pool
	if #pool < 24 then table.insert(pool, part) else part:Destroy() end
end

-- one shape that lives for `d` seconds: step(part, u, t, dt)
function Fx.shape(name, color, d, step, transparency, material)
	local part = Fx.mesh(name, color, transparency, material)
	return Fx.run(d, function(u, t, dt) step(part, u, t, dt) end, function() Fx.free(part) end), part
end

-- ---------------------------------------------------------------- particles
local BOOK = {
	flame = { Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot },
	smoke = { Enum.ParticleFlipbookLayout.Grid4x4, Enum.ParticleFlipbookMode.OneShot },
	bolt = { Enum.ParticleFlipbookLayout.Grid2x2, Enum.ParticleFlipbookMode.Random },
	boom = { Enum.ParticleFlipbookLayout.Grid8x8, Enum.ParticleFlipbookMode.OneShot },
	blaze = { Enum.ParticleFlipbookLayout.Grid8x8, Enum.ParticleFlipbookMode.Loop },
	splash = { Enum.ParticleFlipbookLayout.Grid8x8, Enum.ParticleFlipbookMode.OneShot },
	wisp = { Enum.ParticleFlipbookLayout.Grid2x2, Enum.ParticleFlipbookMode.Random },
}

local function numbers(v)
	if typeof(v) == "number" then return NumberSequence.new(v) end
	if typeof(v) == "NumberSequence" then return v end
	local keys = {}
	for i = 1, #v, 2 do table.insert(keys, NumberSequenceKeypoint.new(v[i], v[i + 1], 0)) end
	return NumberSequence.new(keys)
end

local function range(v) return typeof(v) == "number" and NumberRange.new(v) or NumberRange.new(v[1], v[2]) end

local function colors(v)
	if typeof(v) == "Color3" then return ColorSequence.new(v) end
	if typeof(v) == "ColorSequence" then return v end
	local keys = {}
	for i, c in v do table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#v - 1), c)) end
	return ColorSequence.new(keys)
end

function Fx.emitter(texture, p)
	local e = Instance.new("ParticleEmitter")
	local source = Assets.Textures:FindFirstChild(texture)
	if source then e.TextureContent = source.ColorMapContent end
	local book = BOOK[texture]
	if book and source then
		e.FlipbookLayout, e.FlipbookMode = book[1], book[2]
		if texture == "wisp" then e.FlipbookFramerate = NumberRange.new(0) e.FlipbookStartRandom = true end
		if texture == "bolt" then e.FlipbookFramerate = NumberRange.new(16) e.FlipbookStartRandom = true end
		if texture == "blaze" then e.FlipbookFramerate = NumberRange.new(28, 34) e.FlipbookStartRandom = true end
	end
	e.Lifetime = range(p.life or 0.5)
	e.Speed = range(p.speed or 0)
	e.Size = numbers(p.size or 1)
	e.Transparency = numbers(source and (p.tr or 0) or 1)
	e.Color = colors(p.color or Color3.new(1, 1, 1))
	e.LightEmission = p.le or 0.6
	e.LightInfluence = p.li or 0
	e.Brightness = p.bright or 2
	e.SpreadAngle = p.spread or Vector2.zero
	e.Acceleration = p.accel or Vector3.zero
	e.Drag = p.drag or 0
	e.Rotation = range(p.rot or 0)
	e.RotSpeed = range(p.spin or 0)
	e.ZOffset = p.z or 0
	e.Rate = p.rate or 0
	e.LockedToPart = p.locked or false
	e.EmissionDirection = p.dir or Enum.NormalId.Top
	if p.squash then e.Squash = numbers(p.squash) end
	if p.flat then e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular end
	if p.streak then e.Orientation = Enum.ParticleOrientation.VelocityParallel end
	if p.shape then e.Shape = p.shape end
	if p.inout then e.ShapeInOut = p.inout end
	if p.style then e.ShapeStyle = p.style end
	-- new in Roblox: the picture burns away from its thin parts first. Without it the plain fade still works.
	if p.erode then pcall(function() e.AlphaErosion = numbers(p.erode) end) end
	e.Enabled = (p.rate or 0) > 0
	return e
end

local function longest(v) return typeof(v) == "number" and v or v[2] end

-- burst of n particles at a CFrame (or Vector3), or on an attachment/part
function Fx.emit(texture, where, n, p)
	local host = where
	local temporary
	if typeof(where) ~= "Instance" then
		local cf = typeof(where) == "Vector3" and CFrame.new(where) or where
		if p.box then
			host = Instance.new("Part")
			host.Anchored, host.CanCollide, host.CanQuery, host.CanTouch, host.Transparency = true, false, false, false, 1
			host.Size = p.box
			host.CFrame = cf
			host.Parent = folder
		else
			host = Instance.new("Attachment")
			host.CFrame = cf
			host.Parent = workspace.Terrain
		end
		temporary = host
	end
	local e = Fx.emitter(texture, p)
	e.Enabled = false
	e.Parent = host
	e:Emit(n)
	Debris:AddItem(temporary or e, longest(p.life or 0.5) + 0.1)
	return e
end

-- draws every picture once, far too small to see, so the graphics card already has them
function Fx.warm()
	local a = Instance.new("Attachment")
	a.Parent = workspace.Terrain
	local parts = {} -- the shapes that wear a picture, almost fully see-through
	for _, mesh in Assets.Meshes:GetChildren() do
		if mesh:FindFirstChild("Dress") then
			local part = Fx.mesh(mesh.Name, nil, 0.99)
			Fx.glow(part, 0.02)
			table.insert(parts, part)
		end
	end
	local stop = Fx.run(5, function()
		local cam = workspace.CurrentCamera.CFrame
		a.WorldPosition = cam.Position + cam.LookVector * 6
		for _, part in parts do Fx.place(part, cam * CFrame.new(0, -4, -12), 0.5) end
	end, function()
		a:Destroy()
		for _, part in parts do part:Destroy() end
	end)
	for _, picture in Assets.Textures:GetChildren() do
		local e = Fx.emitter(picture.Name, { life = 2.5, size = 0.01, tr = 0.97, locked = true })
		e.Parent = a
		e:Emit(1)
	end
	return stop
end

-- keeps particles coming until the returned function is called; the last ones fade on their own
function Fx.stream(texture, parent, p)
	local e = Fx.emitter(texture, p)
	e.Parent = parent
	return function()
		if e.Parent then
			e.Enabled = false
			Debris:AddItem(e, longest(p.life or 0.5) + 0.1)
		end
	end, e
end

-- a picture lying flat on the ground
function Fx.ground(texture, pos, life, p)
	p.life, p.speed, p.flat, p.locked = life, 0.002, true, false
	return Fx.emit(texture, CFrame.new(pos + Vector3.new(0, p.lift or 0.12, 0)), 1, p)
end

function Fx.point(parent, position)
	local a = Instance.new("Attachment")
	a.Position = position or Vector3.zero
	a.Parent = parent
	return a
end

function Fx.light(where, color, reach, bright, d)
	local host, temporary = where, nil
	if typeof(where) == "Vector3" then
		host = Instance.new("Attachment")
		host.Position = where
		host.Parent = workspace.Terrain
		temporary = host
	end
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, reach, bright, false
	l.Parent = host
	if d then
		Fx.run(d, function(u) l.Brightness = bright * (1 - u) ^ 1.5 end, function() l:Destroy() if temporary then temporary:Destroy() end end)
	end
	return l
end

-- zigzag bolts from one point to another
function Fx.bolt(a, b, color, width, d)
	local parts = {}
	local n = 7
	local len = (b - a).Magnitude
	local prev = a
	for i = 1, n do
		local p = a:Lerp(b, i / n)
		if i < n then p += Vector3.new(Fx.r(-1, 1), Fx.r(-1, 1), Fx.r(-1, 1)) * len * 0.09 end
		local part = Instance.new("Part")
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Material, part.Color = Enum.Material.Neon, color
		local w = width * (1 - 0.6 * i / n)
		part.Size = Vector3.new(w, w, (p - prev).Magnitude + w)
		part.CFrame = CFrame.lookAt(prev:Lerp(p, 0.5), p)
		part.Parent = folder
		table.insert(parts, part)
		prev = p
	end
	Fx.run(d or 0.14, function(u) for _, p in parts do p.Transparency = u < 0.35 and 0 or (u - 0.35) / 0.65 end end, function() for _, p in parts do p:Destroy() end end)
end

-- ---------------------------------------------------------------- the world
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

function Fx.cast(from, dir, ignore)
	params.FilterDescendantsInstances = { folder, ignore }
	return workspace:Raycast(from, dir, params)
end

function Fx.floor(pos, ignore)
	local hit = Fx.cast(pos + Vector3.new(0, 5, 0), Vector3.new(0, -40, 0), ignore)
	for _ = 1, 8 do -- people standing there are not the floor
		local model = hit and hit.Instance:FindFirstAncestorOfClass("Model")
		if not (model and model:FindFirstChildOfClass("Humanoid")) then break end
		params:AddToFilter(model)
		hit = workspace:Raycast(pos + Vector3.new(0, 5, 0), Vector3.new(0, -40, 0), params)
	end
	return hit and hit.Position or Vector3.new(pos.X, pos.Y - 3, pos.Z), hit
end

-- chunks of the actual floor thrown into the air
function Fx.rocks(pos, n, speed, size, reach, ignore, glow)
	local at, hit = Fx.floor(pos, ignore)
	if not hit then return end
	local color = hit.Instance:IsA("BasePart") and hit.Instance.Color or Color3.fromRGB(110, 110, 115)
	for i = 1, n do
		local a = i / n * 6.283 + Fx.r(-0.3, 0.3)
		local out = Vector3.new(math.cos(a), 0, math.sin(a))
		local p0 = at + out * Fx.r(0.2, 1) * reach
		local v = out * speed * Fx.r(0.25, 0.7) + Vector3.new(0, speed * Fx.r(0.6, 1.15), 0)
		local s = size * Fx.r(0.4, 1.2)
		local axis = Vector3.new(Fx.r(-1, 1), Fx.r(-1, 1), Fx.r(-1, 1)).Unit
		local spin = Fx.r(4, 14)
		local hot = glow and i % 3 == 0
		local life = v.Y / 45 + 0.55
		Fx.shape(i % 2 == 0 and "rockA" or "rockB", hot and glow or color:Lerp(Color3.new(), Fx.r(0.05, 0.4)), life, function(part, u, t)
			local p = p0 + v * t + Vector3.new(0, -45 * t * t, 0)
			local low = at.Y + s * 0.2
			if p.Y < low then p = Vector3.new(p.X, low, p.Z) end
			Fx.place(part, CFrame.new(p) * CFrame.fromAxisAngle(axis, spin * math.min(t, life - 0.45)), s * (1 - math.max(0, u - 0.8) * 5))
		end, 0, hot and Enum.Material.Neon or Enum.Material.Slate)
	end
end

-- slabs of the floor heaved up in a ring, sinking back after a while
function Fx.crater(pos, radius, life, ignore)
	local at, hit = Fx.floor(pos, ignore)
	if not hit then return end
	local color = hit.Instance:IsA("BasePart") and hit.Instance.Color or Color3.fromRGB(110, 110, 115)
	local turn = Fx.r(0, 6)
	Fx.shape("crater", color:Lerp(Color3.new(), 0.25), life, function(part, u, t)
		local k = Fx.pop(math.min(1, t / 0.14))
		local sink = math.max(0, u - 0.7) / 0.3
		local s = radius * (0.7 + 0.3 * k)
		Fx.place(part, CFrame.new(at - Vector3.new(0, sink * radius * 0.35, 0)) * CFrame.Angles(0, turn, 0), Vector3.new(s, radius * math.max(k, 0.02), s))
	end)
end

-- Nothing big may hide the player: animals, water and stone between the camera and the player turn to glass,
-- and anything the camera is inside of all but disappears. During a scene (Fx.scene) only the second part counts.
local CLEAR = { water = true, stone = true }
local function crosses(cf, half, a, b) -- does the line a-b go through this box?
	local p, q = cf:PointToObjectSpace(a), cf:PointToObjectSpace(b)
	local d = q - p
	local t0, t1 = 0, 1
	for _, k in { "X", "Y", "Z" } do
		if math.abs(d[k]) < 1e-4 then
			if math.abs(p[k]) > half[k] then return false end
		else
			local x, y = (-half[k] - p[k]) / d[k], (half[k] - p[k]) / d[k]
			if x > y then x, y = y, x end
			t0, t1 = math.max(t0, x), math.min(t1, y)
			if t0 > t1 then return false end
		end
	end
	return true
end
local veiled = {}
local ghosts = {}
Fx.watched = {} -- the spirits: model -> { spots = { { where, how thick } ... }, parts, veil(k) }
local mist = {}
local reach = 12
RunService:BindToRenderStep("PowerClear", Enum.RenderPriority.Camera.Value + 6, function(dt)
	local char = game:GetService("Players").LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local eye = workspace.CurrentCamera.CFrame.Position
	local heart = root.Position + Vector3.new(0, 0.6, 0)
	local function check(part)
		local goal = 0
		if part.CFrame.Y > -200 and part.Transparency < 0.98 then
			local cf, half = part.CFrame, part.Size / 2
			local p = cf:PointToObjectSpace(eye)
			local near = Vector3.new(math.max(0, math.abs(p.X) - half.X), math.max(0, math.abs(p.Y) - half.Y), math.max(0, math.abs(p.Z) - half.Z)).Magnitude
			if near < 2.5 then goal = 0.94 elseif not Fx.scene and crosses(cf, half * 0.9, eye, heart) then goal = 0.78 end
		end
		local now = veiled[part] or 0
		if goal == 0 and now == 0 then return end
		now += (goal - now) * math.min(1, dt * (goal > now and 26 or 9))
		if goal == 0 and now < 0.02 then now = 0 end
		part.LocalTransparencyModifier = now
		veiled[part] = now > 0 and now or nil
	end
	-- people between the camera and the player: gone during a scene, see-through in play. In play the line is measured
	-- to where the camera wants to be, because Roblox pulls the camera right up to the player when someone solid is in the way
	local from = eye
	if not Fx.scene then
		if (eye - heart).Magnitude > 2 then reach = math.max((eye - heart).Magnitude, reach - dt * 1.5) end
		from = heart - workspace.CurrentCamera.CFrame.LookVector * math.min(reach, 40)
	end
	local to = heart - from
	local now = {}
	if to.Magnitude > 1 then
		for _, near in workspace:GetPartBoundsInRadius(from + to / 2, to.Magnitude / 2 + 3) do
			local model = near:FindFirstAncestorOfClass("Model")
			if model and model ~= char and now[model] == nil and model:FindFirstChildOfClass("Humanoid") then
				local rel = model:GetPivot().Position - from
				local u = rel:Dot(to) / to:Dot(to)
				local wide = Fx.scene and 2 + 5 * (1 - math.clamp(u, 0, 1)) or 3
				now[model] = u > -0.2 and u < 0.9 and (rel - to * u).Magnitude < wide
			end
		end
	end
	for model, inWay in now do
		if inWay then
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") or part:IsA("Decal") then part.LocalTransparencyModifier = Fx.scene and 1 or 0.75 ghosts[part] = model end
			end
		end
	end
	for part, model in ghosts do
		if not now[model] then part.LocalTransparencyModifier = 0 ghosts[part] = nil end
	end
	for _, x in folder:GetChildren() do
		local w = Fx.watched[x]
		if w then
			local goal = 0
			local line = heart - eye
			for _, s in w.spots do
				local rel = s[1] - eye
				if rel.Magnitude < s[2] + 2.2 then goal = 0.95 break end
				local u = rel:Dot(line) / math.max(1, line:Dot(line))
				if not Fx.scene and u > 0 and u < 0.93 and (rel - line * u).Magnitude < s[2] + 0.5 then goal = 0.6 end
			end
			local k = mist[x] or 0
			if goal ~= 0 or k ~= 0 then
				k += (goal - k) * math.min(1, dt * (goal > k and 20 or 7))
				if goal == 0 and k < 0.02 then k = 0 end
				for _, part in w.parts do part.LocalTransparencyModifier = k end
				w.veil(k)
				mist[x] = k > 0 and k or nil
			end
		elseif x:IsA("Model") then
			for _, part in x:GetChildren() do if part:IsA("BasePart") then check(part) end end
		elseif x:IsA("BasePart") and CLEAR[x:GetAttribute("Look")] then
			check(x)
		end
	end
	for x in mist do if not Fx.watched[x] then mist[x] = nil end end
	for part in veiled do -- put away while see-through
		if not part.Parent or not part:IsDescendantOf(folder) then part.LocalTransparencyModifier = 0 veiled[part] = nil end
	end
end)

-- one dark, colorless instant right as something heavy lands
local GuiService = game:GetService("GuiService")
local darkUntil = 0
function Fx.darkFrame(d)
	if GuiService.ReducedMotionEnabled or os.clock() < darkUntil then return end
	darkUntil = os.clock() + 0.8
	local tone = Instance.new("ColorCorrectionEffect")
	tone.Parent = game:GetService("Lighting")
	Fx.run(d + 0.22, function(_, t)
		local k = t < d and 1 or 1 - (t - d) / 0.22
		tone.Brightness, tone.Contrast, tone.Saturation = -0.22 * k, 0.55 * k, -0.75 * k
	end, function() tone:Destroy() end)
end

-- camera shake, softer when far away
local shake = 0
local zoom, zoomGoal, zoomUsed = 0, 0, 0

-- a quick kick of the camera's view: positive widens it, then it settles back
function Fx.punch(degrees)
	if not GuiService.ReducedMotionEnabled then zoom = degrees end
end
-- leans the view in while an attack is being held (0 = normal)
function Fx.lean(degrees)
	zoomGoal = GuiService.ReducedMotionEnabled and 0 or -degrees
end

function Fx.shake(pos, power)
	if GuiService.ReducedMotionEnabled then return end
	local cam = workspace.CurrentCamera
	local d = (cam.CFrame.Position - pos).Magnitude
	shake = math.max(shake, power * math.clamp(1.25 - d / 130, 0, 1))
end
RunService:BindToRenderStep("PowerShake", Enum.RenderPriority.Camera.Value + 5, function(dt)
	zoom += (zoomGoal - zoom) * (1 - math.exp(-dt * (zoom > zoomGoal and 9 or 5)))
	if math.abs(zoom - zoomUsed) > 0.01 then
		local cam = workspace.CurrentCamera
		cam.FieldOfView = math.clamp(cam.FieldOfView - zoomUsed + zoom, 20, 110)
		zoomUsed = zoom
	end
	if shake > 0.01 then
		local t = os.clock() * 27
		local cam = workspace.CurrentCamera
		cam.CFrame *= CFrame.new(math.noise(t, 1) * shake * 0.5, math.noise(t, 7) * shake * 0.5, 0) * CFrame.Angles(math.noise(t, 3) * shake * 0.018, math.noise(t, 9) * shake * 0.018, math.noise(t, 5) * shake * 0.03)
		shake *= math.exp(-dt * 6)
	end
end)

return Fx
