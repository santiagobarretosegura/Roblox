-- The aura: one thin line of light that follows the real outline of the character (head, hair, clothes and all),
-- and a soft glow that sits just off the skin, made from copies of the character's own parts, so it has their exact shape.
local RunService = game:GetService("RunService")
local Config = require(script.Parent.Config)
local Fx = require(script.Parent.Fx)
local Flow = require(script.Parent.Flow)

local Aura = {}
local ALL, V3 = Vector2.new(180, 180), Vector3.new

-- a few small things close to the body. They stay with the body (locked), so running leaves no trail
local DRIFT = {
	Summer = { "flame", { rate = 9, life = { 0.25, 0.45 }, size = { 0, 0.2, 0.3, 0.55, 1, 0.05 }, speed = { 0.4, 1 }, accel = Vector3.new(0, 7, 0), rot = { -20, 20 }, bright = 2, le = 0.5, tr = { 0, 1, 0.2, 0.3, 0.7, 0.5, 1, 1 }, erode = { 0, 0, 1, 0.8 }, z = -0.6 } },
	Fall = { "leaf", { rate = 2.4, life = { 0.9, 1.5 }, size = { 0, 0, 0.2, 0.34, 0.8, 0.28, 1, 0 }, speed = { 0.2, 0.7 }, accel = Vector3.new(0, -1.6, 0), rot = { 0, 360 }, spin = { -120, 120 }, bright = 1.4, le = 0.1, li = 0.2, z = -0.4 } },
	Winter = { "glint", { rate = 6, life = { 0.8, 1.4 }, size = { 0, 0, 0.3, 0.42, 1, 0 }, speed = { 0.1, 0.5 }, accel = Vector3.new(0, 0.8, 0), rot = { 0, 90 }, bright = 1.8, le = 0.7, z = 0.2 } },
	Spring = { "petal", { rate = 3.4, life = { 0.9, 1.5 }, size = { 0, 0, 0.2, 0.3, 0.8, 0.24, 1, 0 }, speed = { 0.3, 0.9 }, accel = Vector3.new(0.3, 1.4, 0), rot = { 0, 360 }, spin = { -160, 160 }, bright = 1.5, le = 0.2, z = -0.4 } },
}

-- licks of light that rise from every part of the body, the head too: they start inside its real shape, so nothing floats around it
local WISP = {
	Spring = { rate = 2.6, life = { 0.55, 0.95 }, size = { 0, 0.15, 0.35, 1.25, 1, 0.3 }, speed = { 0.2, 0.6 }, accel = Vector3.new(0.5, 2.2, 0), spin = { -70, 70 } },
	Summer = { rate = 3.6, life = { 0.35, 0.65 }, size = { 0, 0.2, 0.3, 1.35, 1, 0.2 }, speed = { 0.3, 0.8 }, accel = Vector3.new(0, 5.5, 0), spin = { -40, 40 } },
	Fall = { rate = 2.2, life = { 0.7, 1.1 }, size = { 0, 0.2, 0.4, 1.3, 1, 0.4 }, speed = { 0.1, 0.4 }, accel = Vector3.new(0, 1.3, 0), spin = { -40, 40 } },
	Winter = { rate = 2.4, life = { 0.8, 1.3 }, size = { 0, 0.2, 0.4, 1.35, 1, 0.4 }, speed = { 0.1, 0.35 }, accel = Vector3.new(0, 0.9, 0), spin = { -50, 50 } },
}

local function wear(char)
	local list = {}
	for _, p in char:GetDescendants() do
		-- clothing that stretches over the body can't be copied, but the line still goes around it
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and p.Transparency < 0.9 and not p:FindFirstChildOfClass("WrapLayer") then
			table.insert(list, p)
		end
	end
	return list
end

local function shell(p, color)
	local ok, s = pcall(p.Clone, p)
	if not ok or not s then return nil end
	local mesh
	for _, c in s:GetChildren() do
		if c:IsA("SpecialMesh") then mesh = c c.TextureId = "" else c:Destroy() end
	end
	if s:IsA("MeshPart") then s.TextureID = "" end
	s.Name = "AuraGlow"
	s.Anchored, s.CanCollide, s.CanQuery, s.CanTouch, s.CastShadow, s.Massless = true, false, false, false, false, true
	s.Material, s.Color, s.Transparency = Enum.Material.ForceField, color, 1
	s.Parent = Fx.folder
	return s, mesh
end

-- a.level: 0 gone, 1 normal, more = flaring up. a.stop() fades it out
function Aura.start(char, season)
	local C = Config.Colors[season]
	local a = { level = 1 }
	local level, gone, clock = 0, false, 0
	local glows, parts, places = {}, {}, {}

	local line = Instance.new("Highlight")
	line.Name = "AuraLine"
	line.DepthMode = Enum.HighlightDepthMode.Occluded
	line.FillColor, line.FillTransparency = C.dark:Lerp(C.deep, 0.12), 1 -- the body turns dark against its own light, like a figure in front of a fire
	line.OutlineColor, line.OutlineTransparency = C.line, 1
	line.Adornee, line.Parent = char, Fx.folder

	local wisps = {}
	local function build()
		for _, s in glows do s.glow:Destroy() end
		for _, w in wisps do w[1]() end
		table.clear(glows) table.clear(parts) table.clear(places) table.clear(wisps)
		for _, p in wear(char) do
			for layer = 1, 2 do -- the bright skin of light, and a thinner veil further out
				local glow, mesh = shell(p, layer == 1 and C.glow or C.main)
				if glow then
					table.insert(glows, { body = p, glow = glow, mesh = mesh, scale = mesh and mesh.Scale, seed = #glows * 1.7, veil = layer == 2 })
					parts[#glows] = glow
				end
			end
			if p.Parent == char and Config.Aura.Wisps > 0 and p.Name:find("Hand") == nil then
				local look = table.clone(WISP[season])
				look.rate *= Config.Aura.Wisps * (p.Name == "UpperTorso" and 1.7 or p.Name == "Head" and 1.4 or 1)
				look.locked, look.spread, look.rot = true, ALL, { 0, 360 }
				look.shape, look.style = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
				look.color, look.bright, look.le = { C.hot, C.glow, C.main }, 2.2, 0.75
				look.tr, look.z = { 0, 1, 0.25, 0.25, 0.6, 0.45, 1, 1 }, -0.35 -- behind the body: they show around its edge
				local stop, e = Fx.stream("wisp", p, look)
				table.insert(wisps, { stop, e, look.rate })
			end
		end
	end
	build()
	local changed, dirty = {}, 0
	for _, signal in { char.DescendantAdded, char.DescendantRemoving } do
		table.insert(changed, signal:Connect(function(d) if d:IsA("BasePart") then dirty = clock + 0.3 end end))
	end

	local root = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("HumanoidRootPart")
	local spots, drifts = {}, {}
	local drift = DRIFT[season]
	for _, name in { "UpperTorso", "LowerTorso" } do
		local on = char:FindFirstChild(name)
		if on then
			local spot = Fx.point(on)
			local look = table.clone(drift[2])
			look.rate /= 2
			look.spread, look.locked = ALL, true
			look.color = season == "Summer" and { C.main, C.deep } or season == "Winter" and { C.hot, C.main } or Color3.new(1, 1, 1)
			look.shape, look.style = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
			local stop, e = Fx.stream(drift[1], on, look)
			table.insert(spots, spot)
			table.insert(drifts, { stop, e, look.rate })
		end
	end
	local sole = Fx.point(char:FindFirstChild("HumanoidRootPart") or root, V3(0, -2.4, 0)) -- the light stands under the feet and shines up
	local light = Fx.light(sole, C.light, 9, 0)

	-- two short ends of silk behind the shoulders, like the ones the immortals wear in old paintings
	local silks = {}
	local torso = Config.Aura.Sash and char:FindFirstChild("UpperTorso")
	if torso then
		for side = -1, 1, 2 do
			local from, to = Fx.point(torso, Vector3.new(side * torso.Size.X * 0.36, torso.Size.Y * 0.36, torso.Size.Z * 0.5)), Instance.new("Attachment")
			to.Position, to.Parent = from.WorldPosition, workspace.Terrain
			local s = { from = from, to = to, side = side, p = from.WorldPosition, v = Vector3.zero, beams = {} }
			for i, look in { { C.main, 0.52, 0.12 }, { C.hot, 0.14, 0 } } do -- the cloth, and a bright thread along it
				local beam = Instance.new("Beam")
				beam.Attachment0, beam.Attachment1 = from, to
				beam.FaceCamera, beam.Segments = true, 14
				beam.Width0, beam.Width1 = look[2] * 0.7, look[2] * (i == 1 and 1.25 or 0.5)
				beam.Color = ColorSequence.new(look[1], i == 1 and C.odd or look[1])
				beam.LightEmission, beam.LightInfluence, beam.Brightness, beam.ZOffset = i == 1 and 0.25 or 0.8, 0, i == 1 and 1.5 or 2.5, i == 1 and -0.1 or 0
				beam.Transparency = NumberSequence.new(1)
				beam.Parent = Fx.folder
				s.beams[i] = beam
			end
			table.insert(silks, s)
		end
	end
	local clear = -1
	local rings = Config.Aura.Rings and Flow.make("rings", C, { thin = 0.35 })
	local feet, silk = {}, { Flow.make("veil", C, { thin = 0.3, bright = 0.15 }) }
	for i = 1, Config.Aura.Licks and 2 or 0 do table.insert(feet, Flow.make("licks", C, { thin = 0.3, bright = 0.1 })) end
	local hrp = char:FindFirstChild("HumanoidRootPart") or root
	local calm, ground, look = 1, nil, 0

	local running
	running = RunService.PreRender:Connect(function(dt)
		if not char.Parent then a.stop() end
		clock += dt
		level += ((gone and 0 or a.level) - level) * math.min(1, dt * 11)
		if dirty > 0 and clock > dirty then dirty = 0 build() end
		local k = math.max(0, level)
		local flare = math.min(1.6, math.max(0, k - 1))
		local on = math.min(1, k)
		-- up close (or in first person) it would fill the screen, so it steps aside
		local close = math.clamp((root.Position - workspace.CurrentCamera.CFrame.Position).Magnitude / 2.5 - 1, 0, 1)
		line.OutlineTransparency = 1 - (1 - Config.Aura.Line) * on * close
		line.OutlineColor = C.line:Lerp(C.hot, math.min(0.6, flare * 0.6))
		line.FillTransparency = 1 - math.min(0.85, Config.Aura.Shade + 0.25 * math.min(1, flare)) * on * close
		for i, s in glows do
			-- it breathes a little, each part on its own beat
			local wide = ((s.veil and Config.Aura.Veil or Config.Aura.Glow) + 0.07 * flare) * (1 + 0.35 * math.noise(clock * 2.3, s.seed)) * on
			if s.mesh then s.mesh.Scale = s.scale * (1 + wide * 2 / math.max(0.6, s.body.Size.Magnitude * 0.6)) else s.glow.Size = s.body.Size + Vector3.one * wide * 2 end
			s.glow.Transparency = math.clamp(1 - ((s.veil and Config.Aura.VeilSeen or Config.Aura.GlowSeen) + 0.15 * math.min(1, flare)) * on * close * (1 - s.body.LocalTransparencyModifier), 0, 1)
			places[i] = s.body.CFrame
		end
		if #parts > 0 then workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged) end
		for _, d in drifts do d[2].Rate = d[3] * math.min(3, k * k) end
		for _, w in wisps do w[2].Rate = w[3] * math.min(3, k * k) * close end
		for _, s in silks do -- each end hangs, drifts and follows, never further than its length
			local cf = torso.CFrame
			local rest = s.from.WorldPosition + cf:VectorToWorldSpace(Vector3.new(s.side * (0.75 + 0.25 * math.sin(clock * 1.7 + s.side)), -1.5 + 0.5 * math.sin(clock * 1.3 + s.side * 2), 1.5 + 0.3 * math.sin(clock * 2.1)))
			local h = math.min(dt, 0.033)
			s.v = (s.v + (rest - s.p) * 60 * h) * math.exp(-h * 9)
			s.p += s.v * h
			local d = s.p - s.from.WorldPosition
			if d.Magnitude > 3.1 then s.p = s.from.WorldPosition + d.Unit * 3.1 end
			s.to.WorldPosition = s.p
			s.from.WorldCFrame = CFrame.fromMatrix(s.from.WorldPosition, cf.LookVector * -1, cf.UpVector) -- the curve leaves straight back
			s.to.WorldCFrame = CFrame.fromMatrix(s.p, Vector3.new(0, -1, 0), cf.LookVector)
			for _, beam in s.beams do beam.CurveSize0, beam.CurveSize1 = 0.9, 0.7 + 0.5 * math.sin(clock * 2.6 + s.side) end
		end
		local seenNow = math.floor(on * close * 20) / 20
		if seenNow ~= clear then
			clear = seenNow
			for _, s in silks do
				s.beams[1].Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - 0.8 * clear), NumberSequenceKeypoint.new(0.6, 1 - 0.7 * clear), NumberSequenceKeypoint.new(1, 1) })
				s.beams[2].Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1 - 0.9 * clear), NumberSequenceKeypoint.new(1, 1) })
			end
		end
		-- the ground under the feet
		local v = hrp.AssemblyLinearVelocity
		look -= dt
		if look <= 0 then
			look = 0.1
			local p, hit = Fx.floor(hrp.Position, char)
			ground = hit and hrp.Position.Y - p.Y < 5 and p.Y or nil
		end
		local still = ground and V3(v.X, 0, v.Z).Magnitude < 3 and 1 or 0
		calm += (still - calm) * (1 - math.exp(-dt * (still == 1 and 3 or 9)))
		local base = CFrame.new(hrp.Position.X, ground or hrp.Position.Y - 3, hrp.Position.Z)
		local here = on * close * calm
		if rings then rings.set(base * CFrame.new(0, 0.14, 0) * CFrame.Angles(0, clock * 0.35, 0), 3.5 + 0.12 * math.sin(clock * 1.9) + flare, here * 0.85) end
		for i = 1, #feet do -- each round of tongues rises and dies half a beat after the one before
			local u = (clock * (season == "Summer" and 0.95 or 0.6) + i / 2) % 1
			local s = 1.75 + 0.5 * u + flare * 0.5
			feet[i].set(base * CFrame.Angles(0, i * 2.1 + math.floor(clock * (season == "Summer" and 0.95 or 0.6) + i / 2) * 1.3 + u * 0.5, 0), V3(s, (0.5 + 1.5 * u) * (1 + flare * 0.5), s), here * math.sin(u * math.pi) ^ 1.2 * 0.9)
		end
		for i, p in silk do -- close around the body: it leans and turns with it
			local w = (i == 1 and 1.75 or 2.05) + 0.08 * math.sin(clock * 1.7 + i)
			p.set(hrp.CFrame * CFrame.new(0, -2.9, 0) * CFrame.Angles(0, clock * (i == 1 and 1.5 or -1.1), 0), V3(w, i == 1 and 5.6 or 4.6, w * 0.9), on * close * (0.3 + 0.5 * calm))
		end
		light.Brightness, light.Range = 1.3 * k, 11 + 7 * math.min(flare, 2)
		if gone and level < 0.02 then
			running:Disconnect()
			line:Destroy()
			for _, s in glows do s.glow:Destroy() end
			light:Destroy()
			task.delay(1, sole.Destroy, sole)
			if rings then rings.free() end
			for _, p in feet do p.free() end
			for _, p in silk do p.free() end
			for _, d in drifts do d[1]() end
			for _, s in spots do task.delay(2, s.Destroy, s) end
			for _, w in wisps do w[1]() end
			for _, s in silks do s.beams[1]:Destroy() s.beams[2]:Destroy() s.from:Destroy() s.to:Destroy() end
			for _, x in changed do x:Disconnect() end
		end
	end)

	function a.stop() gone = true end
	return a
end

return Aura
