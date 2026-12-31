-- The short camera scene when the player changes powers: low in front of them, slowly closing in
-- while they gather the power, then thrown back as it bursts out, then back to the normal view.
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")

local Cinematic = {}
local PRIORITY = Enum.RenderPriority.Camera.Value
local current, soon
local Fx = require(script.Parent.Fx)

-- each season has its own camera move. Before the burst: from -> to. After it: where the camera is thrown to.
-- { angle around the player (0 = in front), distance, height, height it looks at, zoom }
local SHOTS = {
	-- follows the dragon round as it winds up, then looks up at its head from below
	Spring = { from = { 2.3, 15, 1.5, 0.5, 0 }, to = { -0.3, 12.5, -1.2, 2.2, -14 }, out = { -0.6, 25, -1.4, 7, 6 }, drift = 0.45 },
	-- low and close while the fire gathers, then tilts up at the opened wings
	Summer = { from = { 0.7, 10, -1.9, 0.4, 0 }, to = { -0.25, 7, -1.6, 1.8, -16 }, out = { -0.1, 23, -1.2, 5.2, 8 }, drift = -0.3 },
	-- looks down on the crouching player inside the wind, then is blown straight back by the roar
	Fall = { from = { -1.5, 7.5, 3.2, -0.6, 0 }, to = { 0.15, 5.2, 1.7, -0.7, -14 }, out = { 0.3, 21, 1.4, 3.6, 12 }, drift = 0.25 },
	-- wide and calm, then rises over the ring of waves
	Winter = { from = { -0.9, 13.5, 2, 0.4, 0 }, to = { 0.35, 9.6, 1.2, 1, -14 }, out = { 0.6, 23, 9.5, 3, 6 }, drift = 0.3 },
}

-- the ultimates are seen from behind and wide, so the player can see what they hit
local ULTIMATE = {
	Spring = { from = { 2.5, 13, 0.5, 1.5, 0 }, to = { 2.75, 22, -0.5, 9, 6 }, out = { 2.85, 27, 6.5, 4, 8 }, drift = 0.12 },
	Summer = { from = { -2.4, 11, 0, 1.5, 0 }, to = { -2.75, 21, 1, 7.5, 6 }, out = { -2.8, 27, 7.5, 3.5, 8 }, drift = -0.12 },
	-- from the front: three tigers stand over the player and look out at us
	Fall = { from = { 0.95, 10, 0.4, 0.6, -6 }, to = { 0.62, 21, 0.8, 5, 4 }, out = { 0.8, 28, 5.5, 3.5, 8 }, drift = 0.2 },
	Winter = { from = { -0.7, 14, 1.5, 1, 0 }, to = { -0.2, 20, 3, 4.5, 4 }, out = { 0.1, 36, 15, 2, 8 }, drift = 0.25 },
}

-- the player's own fall: from the front, low, then back and up as the guardian leaves the body
local FELL = { from = { 0.7, 12, 1, 0, 0 }, to = { 0.45, 12.5, 0.4, 0.6, -4 }, out = { 0.3, 18, 0.6, 4, 2 }, drift = -0.25 }

-- after a win: from the side, a little low, with the guardian behind them and the beaten one in front
local WON = { from = { 2.1, 12, 0.8, 1, 0 }, to = { 1.8, 13, 0.2, 1.6, 0 }, out = { 1.6, 18, -0.2, 3.2, 2 }, drift = -0.15 }

local function smooth(u) u = math.clamp(u, 0, 1) return u * u * (3 - 2 * u) end
local function lerp(a, b, u) return a + (b - a) * u end

-- from one view to another by going around the player, never straight through them
local function around(centre, a, b, focus, mix)
	local p, q = a.Position - centre, b - centre
	local from, to = math.atan2(p.X, p.Z), math.atan2(q.X, q.Z)
	local turn = (to - from + math.pi) % (2 * math.pi) - math.pi
	local angle = from + turn * mix
	local far = lerp(Vector2.new(p.X, p.Z).Magnitude, Vector2.new(q.X, q.Z).Magnitude, mix)
	local pos = centre + Vector3.new(math.sin(angle) * far, lerp(p.Y, q.Y, mix), math.cos(angle) * far)
	return CFrame.lookAt(pos, (a.Position + a.LookVector * math.max(p.Magnitude, 1)):Lerp(focus, mix))
end

local function bars()
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn, gui.DisplayOrder = "PowerScene", true, false, 5
	local pair = {}
	for i = 0, 1 do
		local f = Instance.new("Frame")
		f.BackgroundColor3, f.BorderSizePixel = Color3.new(), 0
		f.AnchorPoint, f.Position, f.Size = Vector2.new(0, i), UDim2.fromScale(0, i), UDim2.fromScale(1, 0)
		f.Parent = gui
		pair[i + 1] = f
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return gui, pair
end

function Cinematic.stop()
	if current then current() end
end

-- glides back to the normal view right away, for when the player wants to go on
function Cinematic.leave()
	if soon then soon() end
end

-- gather, burst, length: seconds from the start of the charge up animation
function Cinematic.play(char, season, gather, burst, length, ultimate)
	local shot = ultimate == "Fell" and FELL or ultimate == "Victory" and WON or (ultimate and ULTIMATE or SHOTS)[season]
	Cinematic.stop()
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root or GuiService.ReducedMotionEnabled then return end
	local gui, pair = bars()
	local hud = Players.LocalPlayer.PlayerGui:FindFirstChild("PowersHud")
	if hud then hud.Enabled = false end
	local tone = Instance.new("ColorCorrectionEffect")
	tone.Parent = Lighting
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude

	local base = CFrame.new(root.Position) * root.CFrame.Rotation
	local t, real, zoom = 0, nil, 0
	local done = false
	local finish = length

	local function stop()
		if done then return end
		done, current, soon = true, nil, nil
		Fx.scene = false
		RunService:UnbindFromRenderStep("PowerSceneBefore")
		RunService:UnbindFromRenderStep("PowerScene")
		local cam = workspace.CurrentCamera
		if real then cam.CFrame = real end
		cam.FieldOfView -= zoom
		gui:Destroy()
		tone:Destroy()
		if hud and hud.Parent then hud.Enabled = true end
	end
	current = stop
	soon = function()
		soon = nil
		length = math.min(length, t + 0.42)
		finish = length
	end
	Fx.scene = true

	-- the normal camera works from where it was last frame, so it gets its own view back first
	RunService:BindToRenderStep("PowerSceneBefore", PRIORITY - 1, function()
		if real then workspace.CurrentCamera.CFrame = real end
	end)
	RunService:BindToRenderStep("PowerScene", PRIORITY + 3, function(dt)
		t += dt
		if t >= finish or not root.Parent then stop() return end
		local cam = workspace.CurrentCamera
		real = cam.CFrame
		-- where the camera sits: angle around the player (0 = straight in front), distance, height, zoom
		local angle, dist, high, look, view
		if t < burst then
			local turn, push = smooth(t / burst), smooth((t - gather * 0.6) / (burst - gather * 0.6))
			local a, b = shot.from, shot.to
			angle, dist, high, look, view = lerp(a[1], b[1], turn), lerp(a[2], b[2], push), lerp(a[3], b[3], push), lerp(a[4], b[4], push), lerp(a[5], b[5], push)
		else
			local k = 1 - (1 - math.min(1, (t - burst) / 0.45)) ^ 4
			local a, b = shot.to, shot.out
			angle = lerp(a[1], b[1], k) + shot.drift * smooth((t - burst) / (length - burst))
			dist, high, look, view = lerp(a[2], b[2], k), lerp(a[3], b[3], k), lerp(a[4], b[4], k), lerp(a[5], b[5], k)
		end
		local target = base.Position + Vector3.new(0, look, 0)
		local pos = (base * CFrame.Angles(0, angle, 0) * CFrame.new(0, high, -dist)).Position
		-- never inside a wall or the floor
		params.FilterDescendantsInstances = { char, workspace:FindFirstChild("PowerEffects") }
		local hit = workspace:Raycast(target, pos - target, params)
		if hit and hit.Instance.Parent:FindFirstChildOfClass("Humanoid") then hit = nil end -- people turn see-through instead
		if hit then pos = hit.Position + (target - pos).Unit * 0.4 end
		-- glide in at the start and back out at the end
		local mix = smooth(t / 0.32) * (1 - smooth((t - (length - 0.42)) / 0.42))
		cam.CFrame = around(base.Position, real, pos, target, mix)
		cam.FieldOfView += view * mix - zoom
		zoom = view * mix
		for _, f in pair do f.Size = UDim2.fromScale(1, 0.095 * mix) end
		local dim = t < burst and smooth(t / burst) * mix or 0
		tone.Brightness, tone.Contrast, tone.Saturation = -0.1 * dim, 0.14 * dim, 0.1 * dim
	end)
end

return Cinematic
