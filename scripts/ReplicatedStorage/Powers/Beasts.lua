-- The guardian spirits: phoenix, tiger, tortoise (with its snake), dragon, and the great snake on its own. Each is one smooth see-through body from
-- Blender with a skeleton inside, so it bends like a living thing. The movement is worked out here, every frame.
-- local b = Beasts.spawn("Tiger")   b.rot.Head = CFrame.Angles(...)   b.place(cframe, size)   b.free()
local Config = require(script.Parent.Config)
local Fx = require(script.Parent.Fx)

local Beasts = {}
local home = script.Parent.Assets:WaitForChild("Spirits")
local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
local WHITE = Color3.new(1, 1, 1)
local sin, cos, clamp = math.sin, math.cos, math.clamp
local ID = CFrame.identity

local LINE = { Phoenix = Color3.fromRGB(255, 206, 120), Tiger = Color3.fromRGB(255, 238, 208), Tortoise = Color3.fromRGB(170, 236, 255), Dragon = Color3.fromRGB(176, 255, 220), Snake = Color3.fromRGB(170, 236, 255) }
-- how see-through each one is when it is fully there: like colored glass with light inside
local SHEER = { Phoenix = 0.08, Tiger = 0.3, Tortoise = 0.12, Dragon = 0.14, Snake = 0.14 }
-- which joints stand for the whole body when the camera asks "is it in my way?", and how thick it is there
local BULK = {
	Phoenix = { { "Body", 1 }, { "Head", 0.5 }, { "Wing2R", 1.2 }, { "Wing2L", 1.2 }, { "Wing3R", 1.4 }, { "Wing3L", 1.4 }, { "Rib13", 0.7 }, { "Rib23", 0.7 }, { "Rib33", 0.7 } },
	Tiger = { { "Chest", 1.3 }, { "Head", 0.9 }, { "Leg1R", 1 }, { "Paw1R", 0.4 }, { "Paw1L", 0.4 }, { "Tail4", 0.4 } },
	Tortoise = { { "Shell", 2.5 }, { "Head", 0.8 }, { "Snake5", 0.5 }, { "Snake9", 0.5 }, { "SnakeHead", 0.5 } },
}
-- loose things: they lag behind the body and ripple. how far, how fast, a different moment for each
local LOOSE = {
	Phoenix = { Crest = { 0.16, 5, 0 } },
	Tiger = { Mane1 = { 0.10, 3.1, 0 }, Mane2 = { 0.08, 3.1, 1.1 }, Mane3 = { 0.07, 3.1, 2.2 }, Beard = { 0.14, 3.6, 0.5 } },
	Tortoise = { Weed = { 0.13, 1.9, 0 } },
	Snake = { ManeR = { 0.10, 2.6, 0 }, ManeL = { 0.10, 2.6, 1.9 }, ManeEndR = { 0.22, 2.6, -1 }, ManeEndL = { 0.22, 2.6, 0.9 } },
	Dragon = {
		ManeR = { 0.12, 3.4, 0 }, ManeL = { 0.12, 3.4, 1.9 }, ManeEndR = { 0.24, 3.4, -1 }, ManeEndL = { 0.24, 3.4, 0.9 }, ManeT = { 0.10, 3.4, 3 }, ManeEndT = { 0.22, 3.4, 2 },
		Beard = { 0.12, 3, 0 }, BeardEnd = { 0.26, 3, -1.1 },
		Whisk1R = { 0.10, 2.7, 0 }, Whisk2R = { 0.22, 2.7, -0.9 }, Whisk3R = { 0.28, 2.7, -1.8 }, Whisk4R = { 0.32, 2.7, -2.7 },
		Whisk1L = { 0.10, 2.7, 1.4 }, Whisk2L = { 0.22, 2.7, 0.5 }, Whisk3L = { 0.28, 2.7, -0.4 }, Whisk4L = { 0.32, 2.7, -1.3 },
	},
}

-- ================================================================ unpacking. The bodies and their pictures are kept inside the
-- place as packed text (made in Blender), and are built once on each player's device, a little per frame, right after joining.
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local HttpService = game:GetService("HttpService")

local function read(name)
	local folder = home:WaitForChild(name)
	local pieces = {}
	for i = 1, folder:GetAttribute("Pieces") do pieces[i] = folder:WaitForChild(tostring(i)).Value end
	return EncodingService:DecompressBuffer(EncodingService:Base64Decode(buffer.fromstring(table.concat(pieces))), Enum.CompressionAlgorithm.Zstd)
end

local N = 1024
@native
local function rows(raw, color, glow, from, to)
	local M = N * N
	for y = from, to do
		local r, g, b, a, e = 0, 0, 0, 0, 0
		for i = y * N, y * N + N - 1 do
			r += buffer.readi8(raw, i)
			g += buffer.readi8(raw, i + M)
			b += buffer.readi8(raw, i + 2 * M)
			a += buffer.readi8(raw, i + 3 * M)
			e += buffer.readi8(raw, i + 4 * M)
			buffer.writeu32(color, i * 4, math.min(r * 4, 255) + math.min(g * 4, 255) * 256 + math.min(b * 4, 255) * 65536 + math.min(a * 6, 255) * 16777216)
			buffer.writeu32(glow, i * 4, math.min(e * 6, 255) * 65793 + 4278190080)
		end
	end
end

local pictures, kept = {}, {}
local function picture(name)
	if pictures[name] then return pictures[name] end
	local raw = read(name)
	task.wait()
	local color, glow = buffer.create(N * N * 4), buffer.create(N * N * 4)
	for y = 0, N - 1, 64 do
		rows(raw, color, glow, y, y + 63)
		task.wait()
	end
	local maps = {}
	local small = buffer.create(N * N)
	for y = 0, N / 2 - 1 do
		for x = 0, N / 2 - 1 do buffer.writeu32(small, (y * N / 2 + x) * 4, buffer.readu32(glow, (y * 2 * N + x * 2) * 4)) end
		if y % 128 == 0 then task.wait() end
	end
	for key, pixels in { ColorMap = color, EmissiveMask = small } do
		local size = key == "ColorMap" and N or N / 2
		local image = assert(AssetService:CreateEditableImage({ Size = Vector2.new(size, size) }), "no memory left for this picture")
		image:WritePixelsBuffer(Vector2.zero, image.Size, pixels)
		maps[key] = Content.fromObject(image)
		table.insert(kept, image)
		task.wait()
	end
	local dress = AssetService:CreateSurfaceAppearanceAsync(maps)
	dress.Name = "Dress"
	dress.AlphaMode = Enum.AlphaMode.Transparency
	pictures[name] = dress
	return dress
end

local plans, begun, began = {}, {}, os.clock()
local function load(kind)
	local raw = read(kind)
	local size = buffer.readu32(raw, 0)
	local d = HttpService:JSONDecode(buffer.readstring(raw, 4, size))
	local vAt = 4 + size
	local uvAt = vAt + d.nv * 6
	local bAt = uvAt + d.nv * 4
	local wAt = bAt + d.nv * 4
	local tAt = wAt + d.nv * 4
	local lo, hi = V(d.lo[1], d.lo[2], d.lo[3]), V(d.hi[1], d.hi[2], d.hi[3])
	local unit = (hi - lo) / 65535
	local list, at = {}, {}
	for i, b in d.bones do
		local here = V(b[3], b[4], b[5])
		at[b[1]] = here
		list[i] = { name = b[1], at = here, up = b[2] ~= "" and b[2] or nil, step = b[2] ~= "" and here - at[b[2]] or here }
	end
	local function spot(i) return lo + V(buffer.readu16(raw, vAt + i * 6), buffer.readu16(raw, vAt + i * 6 + 2), buffer.readu16(raw, vAt + i * 6 + 4)) * unit end
	-- which way the skin faces at each vertex (vertices on a seam of the picture share one answer, so nothing tears)
	local faces = {}
	local function key(i) return buffer.readu16(raw, vAt + i * 6) + buffer.readu16(raw, vAt + i * 6 + 2) * 65536 + buffer.readu16(raw, vAt + i * 6 + 4) * 4294967296 end
	local function measure(ranges)
		for _, r in ranges do
			for i = r[3], r[4] - 1 do
				local a, b, c = buffer.readu16(raw, tAt + i * 6), buffer.readu16(raw, tAt + i * 6 + 2), buffer.readu16(raw, tAt + i * 6 + 4)
				local p = spot(a)
				local n = (spot(b) - p):Cross(spot(c) - p)
				for _, v in { a, b, c } do local k = key(v) faces[k] = (faces[k] or Vector3.zero) + n end
				if i % 2500 == 0 then task.wait() end
			end
		end
	end
	-- sunk: how far it lies under the real skin
	local function layer(ranges, sunk)
		if sunk then
			measure(ranges)
			local place = spot
			spot = function(i)
				local n = faces[key(i)]
				return n and n.Magnitude > 1e-9 and place(i) - n.Unit * sunk or place(i)
			end
		end
		local low, high = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
		for _, r in ranges do for i = r[1], r[2] - 1 do local p = spot(i) low, high = low:Min(p), high:Max(p) end end
		local mid = (low + high) / 2
		local mesh = assert(AssetService:CreateEditableMesh(), "no memory left for this body")
		local bones, ids, uvs = {}, {}, {}
		for i, j in list do bones[i] = mesh:AddBone({ Name = j.name, CFrame = CF(j.at - mid), Virtual = false }) end
		local n = 0
		for _, r in ranges do
			for i = r[1], r[2] - 1 do
				local v = mesh:AddVertex(spot(i) - mid)
				ids[i] = v
				uvs[i] = mesh:AddUV(Vector2.new(buffer.readu16(raw, uvAt + i * 4) / 65535, buffer.readu16(raw, uvAt + i * 4 + 2) / 65535))
				local who, how = {}, {}
				for k = 0, 3 do
					local w = buffer.readu8(raw, wAt + i * 4 + k)
					if w > 0 then table.insert(who, bones[buffer.readu8(raw, bAt + i * 4 + k) + 1]) table.insert(how, w / 255) end
				end
				mesh:SetVertexBones(v, who)
				mesh:SetVertexBoneWeights(v, how)
				n += 1
				if n % 1500 == 0 then task.wait() end
			end
			for i = r[3], r[4] - 1 do
				local a, b, c = buffer.readu16(raw, tAt + i * 6), buffer.readu16(raw, tAt + i * 6 + 2), buffer.readu16(raw, tAt + i * 6 + 4)
				local ok, face = pcall(mesh.AddTriangle, mesh, ids[a], ids[b], ids[c])
				if ok and face then mesh:SetFaceUVs(face, { uvs[a], uvs[b], uvs[c] }) end
				if i % 2500 == 0 then task.wait() end
			end
		end
		-- a mesh that can be edited takes many times the memory, and Roblox only allows so much: keep a finished copy instead.
		-- Precise: otherwise Roblox makes its own coarser copies of the body and of its glass skin after a while, and the two no longer fit
		local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
		mesh:Destroy()
		assert(result == Enum.CreateContentResult.Success, tostring(result))
		table.insert(kept, content)
		local part = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part:SetAttribute("Full", part.Size)
		part:SetAttribute("Mid", mid)
		return part
	end
	local body = layer({ { 0, d.nv, 0, d.nt } })
	body.Name, body.Material = "Body", SMOOTH
	-- the skin once more, as glass: it hides what is behind it inside the see-through body, so the shape stays clear
	local rim = layer(d.shell, 0.025) -- a hair under the skin: at the same depth the two would fight and leave black patches
	rim.Name, rim.Material = "Rim", Enum.Material.Glass
	return { list = list, at = at, layers = { body, rim }, tex = d.tex }
end

-- builds all of them in the background: first every body, then the pictures. A body needs a lot of memory while it is being
-- built and little afterwards, so the pictures have to wait until all four are done.
function Beasts.prepare()
	if begun.all then return end
	begun.all = true
	local order = { "Dragon", "Phoenix", "Tiger", "Tortoise", "Snake" }
	local bodies = {}
	local function try(kind, what, f, ...)
		local ok, result = pcall(f, ...)
		if ok then return result end
		warn("Spirit " .. kind .. ":", result)
	end
	for _, kind in order do bodies[kind] = try(kind, "body", load, kind) end
	for _, kind in order do
		local body = bodies[kind]
		local dress = body and try(kind, "picture", picture, body.tex)
		if dress then
			if dress.Parent then dress = dress:Clone() end -- the snake wears the tortoise's picture
			dress.Parent = body.layers[1]
			plans[kind] = body
		end
	end
end
function Beasts.ready(kind) return plans[kind] ~= nil end

-- stands in for a spirit that isn't built yet (the first seconds after joining): everything works, nothing shows
local function shadow(kind)
	local b = { kind = kind, rot = {}, cf = {}, spots = {}, parts = {}, head = ID, jaw = ID, model = Instance.new("Model") }
	for _, name in { "light", "fade", "glow", "tint", "reset", "free" } do b[name] = function() end end
	local at = ID
	function b.place(cf) at = cf end
	function b.point(_, offset) return at * (offset or Vector3.zero) end
	function b.along(path, s) b.head = CF(path(s)) end
	return b
end
-- one body, ready to be moved. b.pose(size) sets the size; b.bones[layer][i] are its joints in the order of the plan
local function build(kind)
	local p = plans[kind]
	local look = kind == "DragonShort" and "Dragon" or kind
	local b = { kind = look, rot = {}, cf = {}, parts = {}, bones = {}, spots = {}, list = p.list, at = p.at }
	b.model = Instance.new("Model")
	b.model.Name = look
	for i, source in p.layers do
		local part = source:Clone()
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		local made, bones = {}, {}
		for n, j in p.list do
			local bone = Instance.new("Bone")
			bone.Name = j.name
			bone.Parent = j.up and made[j.up] or part
			made[j.name], bones[n] = bone, bone
		end
		part.Parent = b.model
		b.parts[i], b.bones[i] = part, bones
	end
	local body, rim = b.parts[1], b.parts[2]
	local dress = body:FindFirstChild("Dress")
	local full = { body:GetAttribute("Full"), rim:GetAttribute("Full") }
	b.mid = { body:GetAttribute("Mid"), rim:GetAttribute("Mid") }
	local line = Instance.new("Highlight")
	line.FillTransparency, line.OutlineColor, line.DepthMode = 1, LINE[look], Enum.HighlightDepthMode.Occluded
	line.Parent = b.model

	local sizeNow
	function b.grow(size)
		size = math.max(size, 0.02)
		if sizeNow and math.abs(size - sizeNow) <= sizeNow * 0.004 then return sizeNow end
		sizeNow = size
		for i, part in b.parts do
			part.Size = full[i] * size
			for n, j in p.list do b.bones[i][n].CFrame = CF((j.up and j.step or j.at - b.mid[i]) * size) end
		end
		return size
	end

	local white, seen, glowing, veil = nil, nil, nil, 0
	local function outline()
		line.OutlineTransparency = 1 - (1 - (seen or 0)) * (1 - veil) * (Config.SpiritLine or 0.8)
		line.Enabled = line.OutlineTransparency < 0.97
	end
	-- a color: the whole animal is one blazing shape of light. nil: its real self
	function b.light(color)
		if color == white then return end
		if (color == nil) ~= (white == nil) then
			dress.Parent = color == nil and body or nil
			body.Material = color and NEON or SMOOTH
		end
		white = color
		body.Color = color or WHITE
	end
	function b.fade(k)
		k = clamp(k, 0, 1)
		if seen and math.abs(k - seen) < 0.012 and k ~= 0 and k ~= 1 then return end
		seen = k
		body.Transparency = k > 0.985 and 1 or SHEER[look] + (1 - SHEER[look]) * k
		rim.Transparency = k > 0.9 and 1 or 0.62 + 0.38 * k
		outline()
	end
	function b.glow(k)
		if glowing and math.abs(k - glowing) < 0.05 then return end
		glowing = k
		dress.EmissiveStrength = k * 0.95
	end
	function b.tint(color) dress.Color = color end
	function b.reset()
		b.light(nil)
		b.fade(0)
		b.glow(2)
		b.tint(WHITE)
	end
	-- the camera turns whatever is in its way to mist (see Fx)
	b.watch = { spots = b.spots, parts = b.parts, veil = function(k) veil = k outline() end }

	-- loose things trail behind the way it moves
	local was, clock, drift = nil, 0, Vector3.zero
	function b.sway(cf)
		local now = os.clock()
		local dt = now - clock
		clock = now
		if was and dt > 0 and dt < 0.2 then
			local v = cf:VectorToObjectSpace((cf.Position - was) / dt) / 40
			if v.Magnitude > 1 then v = v.Unit end
			drift = drift:Lerp(v, 1 - math.exp(-dt * 7))
		else
			drift = Vector3.zero
		end
		was = cf.Position
		for name, o in LOOSE[look] do
			local w = sin(now * o[2] + o[3]) * o[1]
			b.rot[name] = ANG(w + drift.Y * 0.5, cos(now * o[2] * 0.8 + o[3]) * o[1] * 0.8 - drift.X * 0.5, 0)
		end
	end
	return b
end

local pools = {}
local function borrow(kind)
	local pool = pools[kind]
	return pool and table.remove(pool)
end
local function giveBack(kind, b, keep)
	if not b.model.Parent then return end
	for _, part in b.parts do
		for _, d in part:GetChildren() do
			if d:IsA("ParticleEmitter") or d:IsA("Attachment") and not d:IsA("Bone") or d:IsA("Light") then d:Destroy() end
		end
	end
	Fx.watched[b.model] = nil
	b.model.Parent = nil
	pools[kind] = pools[kind] or {}
	if #pools[kind] < keep then table.insert(pools[kind], b) else b.model:Destroy() end
end
local function start(b)
	table.clear(b.rot)
	table.clear(b.cf)
	table.clear(b.spots)
	b.reset()
	-- if the camera had turned it to mist when it was put away, it must not come back as mist
	for _, part in b.parts do part.LocalTransparencyModifier = 0 end
	b.watch.veil(0)
	b.model.Parent = Fx.folder
	Fx.watched[b.model] = b.watch
	return b
end

function Beasts.spawn(kind)
	if not plans[kind] then return shadow(kind) end
	local b = borrow(kind)
	if not b then
		b = build(kind)
		local list, body, rim = b.list, b.parts[1], b.parts[2]
		local A, B = b.bones[1], b.bones[2]
		local n = 1
		function b.place(cf, size)
			size = b.grow(size)
			n = size
			b.sway(cf)
			body.CFrame, rim.CFrame = cf * CF(b.mid[1] * size), cf * CF(b.mid[2] * size)
			local rot, cfs = b.rot, b.cf
			for i, p in list do
				local turn = rot[p.name] or ID
				if turn.Position ~= Vector3.zero then turn = turn.Rotation + turn.Position * size end
				A[i].Transform, B[i].Transform = turn, turn
				cfs[p.name] = (p.up and cfs[p.up] or cf) * CF(p.step * size) * turn
			end
			for i, s in BULK[kind] do b.spots[i] = { cfs[s[1]].Position, s[2] * size } end
		end
		-- where a point on a joint is in the world
		function b.point(name, offset) return (b.cf[name] or ID) * ((offset or Vector3.zero) * n) end
		function b.free() giveBack(kind, b, 3) end
	end
	return start(b)
end

-- ================================================================ how they move
-- phoenix. p: beat (0..1 of a wing beat), power (how big), lift (wings raised), tuck (wings swept back), neck, tail, t
function Beasts.fly(b, p)
	local a, t = (p.beat or 0) * 6.283, p.t or 0
	local power, lift, tuck = p.power or 0.6, p.lift or 0, p.tuck or 0
	local R = b.rot
	-- the beat runs from the shoulder out to the tip; on the way up the wing folds a little and slips through the air
	local w1 = sin(a) * power * 0.75 + lift * 0.55
	local w2 = sin(a - 0.75) * power * 0.6 + lift * 0.40 - math.max(0, cos(a - 0.3)) * power * 0.35
	local w3 = sin(a - 1.5) * power * 0.7 + lift * 0.30 - math.max(0, cos(a - 0.7)) * power * 0.35
	local fold = math.max(0, cos(a)) * power * 0.30
	local s1, s2, s3 = tuck * 0.55 - fold * 0.5, tuck * 0.75 + fold, tuck * 0.6 + fold * 0.8
	local twist = -cos(a - 0.4) * power * 0.22 -- the wing bites into the air on the way down
	R.Wing1R, R.Wing1L = ANG(twist * 0.5, -s1, w1), ANG(twist * 0.5, s1, -w1)
	R.Wing2R, R.Wing2L = ANG(twist * 0.6, -s2, w2), ANG(twist * 0.6, s2, -w2)
	R.Wing3R, R.Wing3L = ANG(twist * 0.6, -s3, w3), ANG(twist * 0.6, s3, -w3)
	for i = 1, 3 do -- the long feathers bend against the wind they make
		local x = cos(a - 0.5 * i) * power * (0.16 + 0.07 * i) + sin(t * 9 + i * 2) * 0.02
		R["Fan" .. i .. "R"], R["Fan" .. i .. "L"] = ANG(x, -0.05 * i * power * sin(a), 0), ANG(x, 0.05 * i * power * sin(a), 0)
	end
	R.Body = ANG(-cos(a) * power * 0.05, 0, 0)
	R.Neck = ANG((p.neck or 0) + sin(a + 0.6) * 0.08 * power + sin(t * 1.3) * 0.04, (p.turn or 0) + sin(t * 0.7) * 0.06, 0)
	R.Head = ANG((p.head or 0) - sin(a + 0.6) * 0.08 * power, (p.turn or 0) * 0.6, sin(t * 0.9) * 0.08)
	R.Tail = ANG((p.tail or 0) + sin(a - 1) * 0.10 * power, sin(t * 1.1) * 0.06, 0)
	for i = 1, 3 do -- three streamers, each its own long wave
		for k = 1, 6 do
			local wave = 0.09 + 0.022 * k
			R["Rib" .. i .. k] = ANG((p.tail or 0) * 0.3 / (1 + k * 0.3) + sin(t * 3.6 - k * 0.95 + i * 2.1) * wave, sin(t * 2.7 - k * 0.8 + i * 1.3) * wave + (k == 1 and (i - 2) * 0.20 or 0), sin(t * 2.1 - k * 0.7 + i) * 0.10)
		end
	end
	R.LegL, R.LegR = ANG(p.claws or -0.7, 0, 0), ANG((p.claws or -0.7) + 0.08, 0, 0)
end

-- one step of a leg. u: 0..1 of its cycle, on: how much of it the paw is on the ground. returns swing (-1 back .. 1 front), fold 0..1
local function stride(u, on)
	u %= 1
	if u < on then return 1 - 2 * u / on, 0 end
	local k = (u - on) / (1 - on)
	return -cos(k * math.pi), sin(k * math.pi)
end

-- tiger. p: run (0..1 of a stride), gallop 0..1, walk 0..1, roar 0..1, rear (chest up), left, right (front paws forward), push, t
function Beasts.prowl(b, p)
	local t, R = p.t or 0, b.rot
	local u = p.run or 0
	local a = u * 6.283
	local g, w = p.gallop or 0, p.walk or 0
	local still = 1 - math.min(1, g + w)
	local breath = sin(t * 2.3)
	local bend = sin(a) * 0.30 * g
	local slink = sin(a) * w -- shoulders and hips sway against each other
	R.Chest = ANG((p.rear or 0) - bend * 0.5 + breath * 0.012, slink * 0.05, (p.roll or 0) + slink * 0.04)
	R.Hips = ANG(bend - (p.rear or 0) * 0.35 - breath * 0.012, -slink * 0.10, -slink * 0.05)
	local function leg(side, d, walkAt, runAt, front, reach)
		local s1, f1 = stride(u + walkAt, 0.64)
		local s2, f2 = stride(u + runAt, 0.36)
		local s, f = s1 * 0.40 * w + s2 * 0.88 * g, f1 * 0.8 * w + f2 * 1.25 * g
		local load = (1 - f1) * w * 0.07 -- the shoulder blade rises over the leg that carries
		if front then
			R["Arm1" .. side] = ANG(s + f * 0.25 + reach * 1.25, 0, d * reach * 0.12) + V(0, load, 0)
			R["Arm2" .. side] = ANG(-f * 1.15 - reach * 0.35 + breath * 0.01 * still, 0, 0)
			R["Paw1" .. side] = ANG(-f * 0.75 - s * 0.55 * (1 - f) + reach * 0.45, 0, 0)
		else
			R["Leg1" .. side] = ANG(s + f * 0.45 - reach * 1.0, 0, 0) + V(0, load * 0.6, 0)
			R["Leg2" .. side] = ANG(-f * 0.75 - s * 0.10 + reach * 0.5, 0, 0)
			R["Paw2" .. side] = ANG(f * 0.45 - s * 0.55 * (1 - f) - reach * 0.6, 0, 0)
		end
	end
	leg("L", -1, 0.25, 0.48, true, p.left or 0)
	leg("R", 1, 0.75, 0.60, true, p.right or 0)
	leg("L", -1, 0, 0.02, false, p.push or 0)
	leg("R", 1, 0.5, 0.12, false, p.push or 0)
	local roar = p.roar or 0
	local shiver = roar > 0.5 and sin(t * 47) * 0.012 or 0
	R.Neck = ANG((p.neck or 0) + roar * 0.12 + bend * 0.5 + sin(a * 2) * 0.03 * w + breath * 0.02 * still, p.turn or 0, 0)
	R.Head = ANG((p.head or 0) + roar * 0.22 - bend * 0.4 + shiver, (p.turn or 0) * 0.6 - slink * 0.05, sin(t * 0.8) * 0.04 * still)
	R.Jaw = ANG(-roar * 0.66 - 0.04 - breath * 0.02, 0, 0)
	for k = 1, 7 do -- the tail hangs, then curls up at the end, and its tip never rests
		local rest = k <= 2 and -0.42 or k <= 4 and -0.06 or 0.24
		R["Tail" .. k] = ANG(-rest * (1 - 0.7 * g) + sin(t * 2.1 - k * 0.6) * 0.05 + bend * 0.25, sin(t * 1.7 - k * 0.55) * (0.08 + 0.03 * k) - slink * 0.06, 0)
	end
end

-- tortoise. p: rear (front up), stomp (front legs raised 0..1), tuck (hides in the shell 0..1), neck, open (mouth), snake 0..1 (raised), hiss, swim 0..1, t
function Beasts.guard(b, p)
	local t, R = p.t or 0, b.rot
	local tuck = p.tuck or 0
	local swim = (p.swim or 0) * (1 - tuck)
	R.Shell = ANG(p.rear or 0, 0, p.roll or 0)
	for _, s in { { "L", -1, 0 }, { "R", 1, 0.4 } } do
		local n, d = s[1], s[2]
		local lift = (p.stomp or 0) + sin(t * 2 + d) * 0.04
		local row, back = sin(t * 2.1 + s[3]) * swim, sin(t * 2.1 + s[3] + 2.2) * swim
		R["Arm1" .. n] = ANG(lift * 0.7 + row * 0.25, d * (tuck * -1.1 + row * 0.45), d * (lift * 0.75 + row * 0.2)) + V(-d * tuck * 0.9, tuck * 0.5, tuck * 0.9)
		R["Arm2" .. n] = ANG(lift * 0.5 - sin(t * 2.1 + s[3] - 0.9) * swim * 0.35, 0, 0) + V(-d * tuck * 0.5, tuck * 0.6, tuck * 0.5)
		R["Leg1" .. n] = ANG(-(p.rear or 0) * 0.9 + back * 0.3, d * (tuck * 1.1 + back * 0.25), 0) + V(-d * tuck * 0.9, tuck * 0.5, -tuck * 0.9)
		R["Leg2" .. n] = ANG(-sin(t * 2.1 + s[3] + 1.3) * swim * 0.35, 0, 0) + V(-d * tuck * 0.5, tuck * 0.6, -tuck * 0.5)
	end
	R.Neck = ANG((p.neck or 0) + sin(t * 1.7) * 0.05, (p.turn or 0) + sin(t * 0.8) * 0.05, 0) + V(0, 0, tuck * 1.6)
	R.Head = ANG((p.head or 0) - (p.rear or 0) * 0.6 - sin(t * 1.7 - 0.6) * 0.05, (p.turn or 0) * 0.5, sin(t * 0.8) * 0.05) + V(0, -tuck * 0.8, tuck * 1.2)
	R.Jaw = ANG(-(p.open or 0) * 0.6 - 0.03, 0, 0)
	-- the snake climbs up behind the shell, turns over and looks ahead; a slow wave keeps running through it
	local up = p.snake or 1
	for k = 1, 14 do
		local sway = sin(t * 2.2 - k * 0.55) * 0.14
		local x = k <= 5 and -0.36 * up or k >= 9 and k <= 13 and 0.30 * up or 0
		local z = k >= 5 and k <= 8 and 0.785 * up or 0
		R["Snake" .. k] = ANG(x + sin(t * 1.7 - k * 0.5) * 0.05, sway, z)
	end
	R.SnakeHead = ANG(sin(t * 1.9) * 0.08 + (p.hiss or 0) * 0.15, sin(t * 2.2 - 8) * -0.4, 0)
	R.SnakeJaw = ANG((p.hiss or 0) * 0.7 + 0.04, 0, 0)
end

-- ================================================================ the dragon: a head that pulls its long body along a path
-- d.along(path, s, girth, p): path(distance) -> position; s = how far the head has come
-- p: open (mouth 0..1), claw (arms forward), roll, nod, turn. links: about how long it should be; there is a short and a long one
local LINK, NECK = 0.92, 0.30
-- kind: "Dragon" (the usual) or "Snake"
function Beasts.dragon(links, kind)
	kind = kind or "Dragon" -- one length for all: Roblox only leaves room for one dragon in memory
	if not plans[kind] then return shadow(kind) end
	local d = borrow(kind)
	if not d then
		d = build(kind)
		local index, soft = {}, {}
		for i, j in d.list do
			index[j.name] = i
			if LOOSE[kind][j.name] then table.insert(soft, { i, j.name }) end
		end
		local spine = {}
		for i, j in d.list do if j.name:match("^S%d+$") then table.insert(spine, i) end end
		local count = #spine - 1
		d.count = count
		local arms = {}
		for tag, front in kind == "Dragon" and { a = true, b = false } or {} do
			for side, s in { L = -1, R = 1 } do table.insert(arms, { index["Arm1" .. side .. tag], index["Arm2" .. side .. tag], s, front and 0 or 1.6 }) end
		end
		local head, jaw = index.Head, index.Jaw
		local world = {}
		local longest = d.at[d.list[spine[#spine]].name].Z -- how long it is when straight
		local jawAt = d.list[jaw].step

		function d.along(path, s, girth, p)
			p = p or {}
			girth = d.grow(girth)
			local t = p.t or 0
			local step = girth * LINK
			-- the head looks along the path, a little ahead of its own nose; "up" is carried down the body so it never flips over
			local prev = path(s)
			local ahead = prev - path(s - step * 1.2)
			local look = ahead.Magnitude > 0.001 and ahead.Unit or Vector3.zAxis
			local up = p.up or (math.abs(look.Y) > 0.97 and V(0, 0, 1) or Vector3.yAxis)
			up = up - look * up:Dot(look)
			up = up.Magnitude > 0.01 and up.Unit or Vector3.xAxis
			local headCf = CFrame.lookAt(prev, prev + look, up) * ANG((p.nod or 0) + sin(t * 2.4) * 0.05, (p.turn or 0) + sin(t * 1.7) * 0.06, p.roll or 0)
			d.head = headCf
			d.sway(headCf)
			d.rot.Jaw = ANG(-(p.open or 0) * 0.55 - 0.03, 0, 0)
			d.jaw = headCf * CF(jawAt * girth) * d.rot.Jaw
			world[head] = headCf
			local here = path(s - girth * NECK)
			local mid, low, high = Vector3.zero, here, here
			table.clear(d.spots)
			local dirWas = look
			for i, at in spine do
				local nxt = path(s - girth * NECK - i * step)
				local dir = here - nxt
				dir = dir.Magnitude > step * 0.05 and dir.Unit or dirWas
				-- a joint looks halfway between the link before it and the one after it: that keeps bends round
				local both = dir + dirWas
				local face = both.Magnitude > 0.05 and both.Unit or dir
				up = up - face * up:Dot(face)
				up = up.Magnitude > 0.05 and up.Unit or face:Cross(Vector3.xAxis).Unit
				world[at] = CFrame.lookAt(here, here + face, up)
				if i % 2 == 1 then table.insert(d.spots, { here, girth * 0.7 }) end
				mid += here
				dirWas = dir
				here = nxt
			end
			mid /= #spine
			-- the box Roblox uses to decide whether it is on the screen sits around the middle of the body
			local tail = world[spine[#spine]].Position
			local run = prev - tail
			local box = CFrame.lookAt(mid, mid + (run.Magnitude > 0.1 and run or look), math.abs(run.Unit.Y) > 0.98 and Vector3.xAxis or Vector3.yAxis)
			for n, part in d.parts do
				part.CFrame = box
				local bones, off, back = d.bones[n], d.mid[n], box:Inverse()
				local function set(i, cf) bones[i].Transform = CF((off - d.list[i].at) * girth) * back * cf end
				set(head, headCf)
				for _, at in spine do set(at, world[at]) end
				bones[jaw].Transform = d.rot.Jaw
				for _, x in soft do bones[x[1]].Transform = d.rot[x[2]] or ID end
				for _, arm in arms do
					local swing = sin(t * 3.2 + arm[3] * 0.8 + arm[4]) * 0.30
					bones[arm[1]].Transform = ANG(swing + (p.claw or 0) * 0.9 - 0.15, arm[3] * 0.12 * sin(t * 2.3), arm[3] * -0.15)
					bones[arm[2]].Transform = ANG(sin(t * 3.2 + arm[3] * 0.8 + arm[4] - 0.9) * 0.30 + (p.claw or 0) * 0.5 + 0.15, 0, 0)
				end
			end
		end
		function d.free() giveBack(kind, d, 3) end
	end
	return start(d)
end
-- ================================================================ showing one for a while
-- step(b, u, t, dt) every frame. It glows into view, becomes solid, and glows away again. Its real colors stay on the whole
-- time: swapping them for plain light made some pieces flash the wrong color for a moment.
-- o: into (seconds of light at the start), leave (seconds of light at the end), links
function Beasts.show(kind, C, d, step, o)
	o = o or {}
	local into, leave = o.into or 0.13, o.leave or 0.22
	local b = (kind == "Dragon" or kind == "Snake") and Beasts.dragon(o.links, kind) or Beasts.spawn(kind)
	return Fx.run(d, function(u, t, dt)
		step(b, u, t, dt)
		local left = d - t
		if t < into then
			b.glow(2.4)
			b.fade(0.85 - 0.85 * math.min(1, t / into * 1.3))
		elseif left < leave then
			b.glow(2 + 0.5 * (1 - left / leave))
			b.fade((1 - left / leave) ^ 1.3)
		else
			b.fade(o.tr or 0)
			b.glow(math.min(o.glow or 1.6, 2) + 1.5 * math.max(0, 1 - (t - into) / 0.3))
		end
	end, function()
		if o.done then o.done(b) end
		b.free()
	end), b
end

return Beasts
