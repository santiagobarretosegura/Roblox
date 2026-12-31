-- The world's mood. While the player's power is on, the light slowly turns to a misty night in that season's color, so the
-- spirits and their light stand out; it turns back when the power goes off. Only the player's own screen changes.
-- Config.Mood.On = false switches it off.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Config = require(script.Parent.Config)

local Mood = {}
local day, now, from, goal
local u, long = 1, 1
local tone, air, bloom, made

-- the plain Baseplate turns to dark wet stone, and back. k: 0 as it was, 1 stone
local plate
local function ground(k)
	if not plate then
		local part = Config.Mood.Stone and workspace:FindFirstChild("Baseplate")
		if not (part and part:IsA("BasePart")) then return end
		plate = { part = part, color = part.Color, material = part.Material, shine = part.Reflectance, grid = {} }
		for _, x in part:GetChildren() do if x:IsA("Texture") or x:IsA("Decal") then plate.grid[x] = x.Transparency end end
	end
	local p = plate
	p.part.Color = p.color:Lerp(Color3.fromRGB(78, 83, 98), k)
	p.part.Reflectance = p.shine + (0.14 - p.shine) * k
	p.part.Material = k > 0.5 and Enum.Material.Slate or p.material -- swapped halfway, when the light is changing the most
	for x, was in p.grid do x.Transparency = was + (1 - was) * k end
	if k <= 0 then plate = nil end
end
local stone = 0

local function read()
	air, bloom = Lighting:FindFirstChildOfClass("Atmosphere"), Lighting:FindFirstChildOfClass("BloomEffect")
	return {
		clock = Lighting.ClockTime, bright = Lighting.Brightness, ambient = Lighting.Ambient, outdoor = Lighting.OutdoorAmbient,
		tint = Color3.new(1, 1, 1), contrast = 0, sat = 0,
		dense = air and air.Density or 0, haze = air and air.Haze or 0, sky = air and air.Color or Color3.new(1, 1, 1), decay = air and air.Decay or Color3.new(1, 1, 1),
		bloom = bloom and bloom.Intensity or 0, size = bloom and bloom.Size or 24, limit = bloom and bloom.Threshold or 2,
	}
end

local function mix(a, b, k)
	local m = {}
	for key, x in a do m[key] = typeof(x) == "Color3" and x:Lerp(b[key], k) or x + (b[key] - x) * k end
	return m
end

local function apply(m)
	Lighting.ClockTime, Lighting.Brightness, Lighting.Ambient, Lighting.OutdoorAmbient = m.clock, m.bright, m.ambient, m.outdoor
	tone.TintColor, tone.Contrast, tone.Saturation = m.tint, m.contrast, m.sat
	if air then air.Density, air.Haze, air.Color, air.Decay = m.dense, m.haze, m.sky, m.decay end
	if bloom then bloom.Intensity, bloom.Size, bloom.Threshold = m.bloom, m.size, m.limit end
end

-- season: its name, or nil for the normal day. seconds: how long the change takes
function Mood.set(season, seconds)
	if not Config.Mood.On then return end
	if not day then
		if not season then return end
		day = read()
		now = day
		tone = Instance.new("ColorCorrectionEffect")
		tone.Name, tone.Parent = "PowerMood", Lighting
	end
	from, u, long = now, 0, seconds or 1.5
	if season then
		local C = Config.Colors[season]
		local soft = Color3.fromRGB(132, 138, 166):Lerp(C.deep, 0.18)
		goal = {
			clock = Config.Mood.Clock, bright = Config.Mood.Light, ambient = soft, outdoor = soft:Lerp(Color3.new(1, 1, 1), 0.08),
			tint = Color3.new(1, 1, 1):Lerp(C.light, 0.1), contrast = 0.06, sat = 0.08,
			dense = 0.36, haze = 1.6, sky = Color3.fromRGB(70, 78, 100):Lerp(C.main, 0.12), decay = Color3.fromRGB(30, 34, 52):Lerp(C.deep, 0.25),
			bloom = 0.45, size = 26, limit = 1.5,
		}
	else
		goal = day
	end
	if made then return end
	made = RunService.PreRender:Connect(function(dt)
		if u >= 1 then return end
		u = math.min(1, u + dt / long)
		now = mix(from, goal, u * u * (3 - 2 * u))
		apply(now)
		stone = goal == day and math.min(stone, 1 - u) or math.max(stone, u)
		ground(stone)
		if u >= 1 and goal == day then
			made:Disconnect()
			tone:Destroy()
			made, day, tone = nil, nil, nil
		end
	end)
end

return Mood
