-- The flowing shapes and small pictures from Blender. They are kept inside the place as packed text (nothing on anyone's
-- account) and are built once on each player's device, a little per frame, right after joining.
local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local HttpService = game:GetService("HttpService")

local Shapes = {}
local Assets = script.Parent.Assets
local kept = {} -- they disappear if nothing holds on to them
local V = Vector3.new

local function read(folder)
	local pieces = {}
	for i = 1, folder:GetAttribute("Pieces") do pieces[i] = folder:WaitForChild(tostring(i)).Value end
	return EncodingService:DecompressBuffer(EncodingService:Base64Decode(buffer.fromstring(table.concat(pieces))), Enum.CompressionAlgorithm.Zstd)
end

local function picture(folder)
	local image = assert(AssetService:CreateEditableImage({ Size = folder:GetAttribute("Size") }), "no memory left for this picture")
	image:WritePixelsBuffer(Vector2.zero, image.Size, read(folder))
	-- particles only show a picture in this form
	local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(image))
	assert(result == Enum.CreateContentResult.Success, tostring(result))
	-- the skins of the water shapes need the picture itself; for particles the finished copy is enough
	if string.find(folder.Name, "water") then table.insert(kept, image) else image:Destroy() end
	table.insert(kept, content)
	local d = Instance.new("Decal")
	d.Name, d.ColorMapContent, d.Parent = folder.Name, content, Assets.Textures
	return image
end

local function shape(raw, base, d, dress)
	local lo, unit = V(table.unpack(d.lo)), (V(table.unpack(d.hi)) - V(table.unpack(d.lo))) / 65535
	local ulo = Vector2.new(table.unpack(d.ulo))
	local uunit = (Vector2.new(table.unpack(d.uhi)) - ulo) / 65535
	local mid = (V(table.unpack(d.lo)) + V(table.unpack(d.hi))) / 2
	local uvAt = base + d.at + d.nv * 6
	local cAt = uvAt + d.nv * 4
	local tAt = cAt + d.nv * 4
	local vAt = base + d.at
	local mesh = assert(AssetService:CreateEditableMesh(), "no memory left for this shape")
	local ids, uvs, colors = {}, {}, {}
	for i = 0, d.nv - 1 do
		ids[i] = mesh:AddVertex(lo + V(buffer.readu16(raw, vAt + i * 6), buffer.readu16(raw, vAt + i * 6 + 2), buffer.readu16(raw, vAt + i * 6 + 4)) * unit - mid)
		uvs[i] = mesh:AddUV(ulo + Vector2.new(buffer.readu16(raw, uvAt + i * 4), buffer.readu16(raw, uvAt + i * 4 + 2)) * uunit)
		local c = cAt + i * 4
		colors[i] = mesh:AddColor(Color3.fromRGB(buffer.readu8(raw, c), buffer.readu8(raw, c + 1), buffer.readu8(raw, c + 2)), buffer.readu8(raw, c + 3) / 255)
		if i % 1500 == 1499 then task.wait() end
	end
	for i = 0, d.nt - 1 do
		local a, b, c = buffer.readu16(raw, tAt + i * 6), buffer.readu16(raw, tAt + i * 6 + 2), buffer.readu16(raw, tAt + i * 6 + 4)
		local ok, face = pcall(mesh.AddTriangle, mesh, ids[a], ids[b], ids[c])
		if ok and face then
			mesh:SetFaceColors(face, { colors[a], colors[b], colors[c] })
			mesh:SetFaceUVs(face, { uvs[a], uvs[b], uvs[c] })
		end
		if i % 1500 == 1499 then task.wait() end
	end
	-- a mesh that can be edited takes many times the memory, and Roblox only allows so much: keep a finished copy instead
	local result, content = AssetService:CreateDataModelContentAsync(Content.fromObject(mesh))
	mesh:Destroy()
	assert(result == Enum.CreateContentResult.Success, tostring(result))
	table.insert(kept, content)
	local part = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
	part.Name, part.Material, part.DoubleSided = d.name, Enum.Material.SmoothPlastic, true
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part:SetAttribute("Off", mid)
	part:SetAttribute("Look", d.look)
	if dress then
		local s = dress:Clone()
		s.Name, s.Parent = "Dress", part
	end
	part.Parent = Assets.Meshes
end

-- builds every shape of one pack, a little per frame. each(name) is called as soon as a shape is ready
local function try(what, f, ...)
	local ok, result = pcall(f, ...)
	if not ok then warn("Power shape " .. what .. ":", result) end
	task.wait()
	return ok and result or nil
end
function Shapes.unpack(pack, each, dresses)
	local raw = read(Assets:WaitForChild("Packed"):WaitForChild(pack))
	local size = buffer.readu32(raw, 0)
	for _, d in HttpService:JSONDecode(buffer.readstring(raw, 4, size)) do
		try(d.name, shape, raw, 4 + size, d, dresses and dresses[d.look])
		if each then try(d.name, each, d.name) end
	end
end

-- builds everything the powers need; returns when it is done
function Shapes.prepare()
	local home = Assets:WaitForChild("Packed")
	local images = {}
	local dresses = { silk = home:WaitForChild("silk") }
	for _, name in { "water", "waterGlow", "drop", "wisp", "petal", "leaf", "feather", "claw", "splash" } do
		images[name] = try(name, picture, home:WaitForChild(name))
	end
	if images.water and images.waterGlow then
		dresses.water = try("water", function()
			local s = AssetService:CreateSurfaceAppearanceAsync({ ColorMap = Content.fromObject(images.water), EmissiveMask = Content.fromObject(images.waterGlow) })
			s.AlphaMode, s.EmissiveStrength = Enum.AlphaMode.Transparency, 0.35
			return s
		end)
	end
	Shapes.unpack("shapes", nil, dresses)
end

return Shapes
