-- Fills in the health bar, power bar, avatar icon and charge indicator, and keeps them a good size on every screen.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Powers = game:GetService("ReplicatedStorage"):WaitForChild("Powers")
local Config = require(Powers:WaitForChild("Config"))
local Energy = require(Powers:WaitForChild("Energy"))
local Sounds = require(Powers:WaitForChild("Sounds"))

local player = Players.LocalPlayer
local hud = script.Parent
local status, charge, refused, controls = hud:WaitForChild("Status"), hud:WaitForChild("Charge"), hud:WaitForChild("Refused"), hud:WaitForChild("Controls")
local TIERS = { "Light", "Medium", "Heavy" }
local PLAIN, RED, SHORT = Color3.fromRGB(140, 150, 176), Color3.fromRGB(226, 62, 62), Color3.fromRGB(255, 196, 92)
local HEALTH = Color3.fromRGB(74, 201, 106)

-- this replaces Roblox's own health bar
task.spawn(function()
	for _ = 1, 10 do
		if pcall(StarterGui.SetCoreGuiEnabled, StarterGui, Enum.CoreGuiType.Health, false) then break end
		task.wait(0.5)
	end
end)
task.spawn(function()
	for _ = 1, 4 do
		local ok, picture = pcall(Players.GetUserThumbnailAsync, Players, player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size180x180)
		if ok then status.Avatar.Image = picture break end
		task.wait(2)
	end
end)

local function fit()
	local v = workspace.CurrentCamera.ViewportSize
	local k = math.clamp(math.min(v.X / 1280, v.Y / 720), 0.62, 1.7)
	status.UIScale.Scale, charge.UIScale.Scale, refused.UIScale.Scale = k, k, k
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	-- on a phone the bottom left corner is the thumbstick, so the bars sit just above it
	status.Position = touch and UDim2.new(0, 12, 0.56, 0) or UDim2.new(0, 18, 1, -controls.AbsoluteSize.Y - 26)
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
controls:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(fit)
fit()

local lost = { Health = 1, Power = 1 }
local function fill(name, now, most, color, dt)
	local bar = status[name]
	local u = math.clamp(now / math.max(most, 1), 0, 1)
	-- the white strip shows what was just lost, then catches up
	lost[name] = math.max(u, lost[name] - dt * 0.55)
	bar.Area.Fill.Size, bar.Area.Lost.Size = UDim2.fromScale(u, 1), UDim2.fromScale(lost[name], 1)
	bar.Area.Fill.BackgroundColor3 = color
	bar.Words.Text = name .. " " .. math.floor(now + 0.5) .. " / " .. math.floor(most + 0.5)
end

local seen, pop, lastTier = 0, 0, 0
local home = status.Power.Position
local word, big -- the support move's and the ultimate's words in the controls
RunService.PreRender:Connect(function(dt)
	local me = Energy.mine
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local now = os.clock()
	local C = me.power and Config.Colors[me.power]
	local color = C and C.main or PLAIN

	if hum then
		local low = hum.Health / math.max(hum.MaxHealth, 1) < 0.3
		fill("Health", hum.Health, hum.MaxHealth, low and RED:Lerp(Color3.new(1, 1, 1), 0.2 + 0.2 * math.sin(now * 8)) or HEALTH, dt)
	end
	local have = Energy.now(me.energy)
	fill("Power", have, Config.MaxPower, color, dt)
	status.Avatar.Ring.Color = C and C.main or Color3.fromRGB(196, 202, 216)
	status.Season.Text = me.power and Config.Names[me.power] .. ": " .. Config.Guardian[me.power] or "No power on"

	-- the support move is paid from the power bar: a notch shows its price there, and its word says the price or the wait
	local s = me.power and Config.Support[me.power]
	local on, rest = me.buff and (me.buffUntil or 0) - now or 0, (me.restUntil or 0) - now
	if s and on > 0 then status.Season.Text = s.Name .. ": " .. s.Says .. ", " .. math.ceil(on) .. " s" end
	local mark = status.Power.Area.Mark
	mark.Visible = s ~= nil
	if s then
		mark.Position = UDim2.fromScale(s.Cost / Config.MaxPower, 0)
		mark.BackgroundTransparency = rest > 0 and 0.7 or 0.1
	end
	word = word and word.Parent and word or hud:FindFirstChild("Support", true)
	if word then
		local able = s and rest <= 0 and have >= s.Cost
		word.Text = (word:GetAttribute("Says") or "Support") .. (not s and "" or rest > 0 and " (" .. math.ceil(rest) .. " s)" or " (" .. s.Cost .. " power)")
		word.TextTransparency = (able or not s) and 0 or 0.5
	end
	local ult, wait_ = me.power and Config.Ultimate[me.power], (me.ultimateUntil or 0) - now
	big = big and big.Parent and big or hud:FindFirstChild("Ultimate", true)
	if big then
		big.Text = (big:GetAttribute("Says") or "Ultimate") .. (not ult and "" or wait_ > 0 and " (" .. math.ceil(wait_) .. " s)" or " (" .. ult.Cost .. " power)")
		big.TextTransparency = (not ult or wait_ <= 0 and have >= ult.Cost) and 0 or 0.5
	end
	-- the slice of power that letting go right now would spend
	local hold = me.holding
	local spend = status.Power.Area.Spend
	if hold then
		local cost = Config.Cost[hold.kind][hold.tier]
		spend.Position = UDim2.fromScale(math.max(0, have - cost) / Config.MaxPower, 0)
		spend.Size = UDim2.fromScale(math.min(cost, have) / Config.MaxPower, 1)
		spend.BackgroundTransparency = 0.45 + 0.2 * math.sin(now * 12)
	else
		spend.BackgroundTransparency = 1
	end

	-- the charge indicator
	charge.Visible = hold ~= nil
	if hold then
		local t = now - hold.t0
		local costs = Config.Cost[hold.kind]
		local best = Energy.best(me.energy, hold.kind)
		-- how far each piece has filled: it is full the moment that level is ready
		local from = { 0, 0, Config.MediumAt }
		local to = { 0, Config.MediumAt, Config.HeavyAt }
		for i, name in TIERS do
			local seg = charge.Track[name]
			local able = best >= i
			local u = i == 1 and 1 or math.clamp((t - from[i]) / (to[i] - from[i]), 0, 1)
			seg.Fill.Size = UDim2.fromScale(able and u or 0, 1)
			seg.Fill.BackgroundColor3 = i <= hold.tier and (i == hold.tier and C.hot or color) or color:Lerp(Color3.new(), 0.35)
			seg.Edge.Color = i == hold.tier and Color3.new(1, 1, 1) or Color3.fromRGB(14, 16, 24)
			seg.Cost.Text = (able and name or "Needs") .. " " .. costs[i]
			seg.Cost.TextColor3 = able and Color3.new(1, 1, 1) or SHORT
			seg.Cost.TextTransparency = i == hold.tier and 0 or 0.25
		end
		if hold.tier ~= lastTier then pop = lastTier == 0 and 0 or 1 lastTier = hold.tier end
		charge.Now.Text = TIERS[hold.tier] .. " long range"
		charge.Now.TextColor3 = C.hot
	else
		lastTier = 0
	end
	pop = math.max(0, pop - dt * 5)
	charge.Now.TextSize = 21 + 9 * pop

	-- not enough power
	if me.refused ~= seen then
		seen = me.refused
		refused.Text = me.text or ""
		Sounds.mine("refuse")
	end
	local since = now - seen
	refused.Visible = seen > 0 and since < 1.1
	refused.TextTransparency = math.clamp((since - 0.7) / 0.4, 0, 1)
	refused.UIStroke.Transparency = refused.TextTransparency
	local shake = seen > 0 and me.short and math.max(0, 1 - since / 0.4) or 0
	status.Power.Position = home + UDim2.fromOffset(math.sin(now * 60) * 6 * shake, 0)
	status.Power.Edge.Color = shake > 0 and SHORT or Color3.fromRGB(14, 16, 24)
end)