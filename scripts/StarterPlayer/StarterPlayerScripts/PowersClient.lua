-- Reads the player's buttons, plays the moves right away, and shows other players' moves too.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Powers = ReplicatedStorage:WaitForChild("Powers")
local Config = require(Powers:WaitForChild("Config"))
local Poser = require(Powers:WaitForChild("Poser"))
local Moves = require(Powers:WaitForChild("Moves"))
local Fx = require(Powers:WaitForChild("Fx"))
local Cinematic = require(Powers:WaitForChild("Cinematic"))
local Energy = require(Powers:WaitForChild("Energy"))
local Companion = require(Powers:WaitForChild("Companion"))
local Defeat = require(Powers:WaitForChild("Defeat"))
local Mood = require(Powers:WaitForChild("Mood"))
local me = Energy.mine
local Action = Powers:WaitForChild("Action")
local Inputs = ReplicatedStorage:WaitForChild("Inputs"):WaitForChild("PowersInput")

local player = Players.LocalPlayer

-- get every picture and shape ready before the first attack, otherwise the first one shows nothing
task.spawn(function()
	require(Powers:WaitForChild("Shapes")).prepare()

	local list = {}
	for _, d in Powers.Assets:GetDescendants() do if not d:IsA("StringValue") then table.insert(list, d) end end
	local ready = Instance.new("Folder")
	for _, picture in Powers.Assets.Textures:GetChildren() do
		local e = Fx.emitter(picture.Name, {})
		e.Parent = ready
		table.insert(list, e)
	end
	-- only what has to be downloaded; the rest was built here a moment ago and has nothing to wait for
	local wait_ = {}
	for _, d in list do
		local ok, c = pcall(function() return d:IsA("MeshPart") and d.MeshContent or d:IsA("ParticleEmitter") and d.TextureContent or d.ColorMapContent end)
		if ok and c and c.SourceType == Enum.ContentSourceType.Uri then table.insert(wait_, d) end
	end
	game:GetService("ContentProvider"):PreloadAsync(wait_)
	Fx.warm()
	task.spawn(require(Powers.Beasts).prepare)
	require(Powers.Sounds).warm()
	ready:Destroy()
end)

-- ================================================================ showing moves, on any character
local shown = {} -- [character] = what is currently drawn on it

local function state(char)
	local s = shown[char]
	if not s then
		s = {}
		shown[char] = s
		char.AncestryChanged:Connect(function(_, parent)
			if not parent then
				if s.hold then s.hold.stop() end
				if s.aura then s.aura() end
				if s.pal then s.pal.stop() end
				if s.buff then s.buff() end
				if s.ctx then s.ctx.cancelled = true end
				shown[char] = nil
			end
		end)
	end
	return s
end

local function context(char, power, dir, rate, throw)
	local root = char:FindFirstChild("HumanoidRootPart")
	return root and { char = char, root = root, power = power, dir = dir, rate = rate or 1, throw = throw or 1, mine = char == player.Character }
end

local function lightAura(char, power)
	local s = state(char)
	if s.aura then s.aura() end
	local c = context(char, power)
	if c then s.aura, s.look = Moves.aura(c) end
	if s.pal then s.pal.stop() end
	s.pal = Companion.start(char, power)
	s.power = power
end

local function dropHold(s)
	if s.hold then
		if s.ctx and s.ctx.mine then Fx.lean(0) end
		if s.ctx then s.ctx.holding = nil end
		s.hold.stop()
		s.hold = nil
		if s.pal then s.pal.hide(false) end
	end
end

local show = {}
local posing = false -- the pose after a win is on: any button ends it

function show.power(char, power)
	local s = state(char)
	if s.aura then s.aura() s.aura, s.look = nil, nil end
	if s.pal then s.pal.stop() s.pal = nil end
	if s.buff then s.buff() s.buff = nil end
	s.power = nil
	if s.ctx then s.ctx.cancelled = true end
	if char == player.Character then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if power == "" and hum and hum.Health <= 0 then -- the night stays until they are back
			task.delay(3.6, function() if not me.power then Mood.set(nil, Config.Mood.Back) end end)
		else
			Mood.set(power ~= "" and power or nil, power ~= "" and Config.Mood.Into or Config.Mood.Back)
		end
	end
	if power == "" then return end
	local c = context(char, power)
	if not c then return end
	s.ctx = c
	s.power = power
	Poser.play(char, power .. "Charge", { fade = 0.12, out = 0.25 })
	local marks = Poser.info(power .. "Charge").marks
	if c.mine then Cinematic.play(char, power, marks.gather, marks.burst, Config.Charge[power]) end
	-- the aura flickers up while charging and flares when the power bursts out
	s.aura, s.look = Moves.charge(c)
	s.pal = Companion.start(char, power, Config.Charge[power] - 0.3)
end

function show.hold(char)
	local s = state(char)
	if not s.power then return end
	dropHold(s)
	local c = context(char, s.power)
	if not c then return end
	s.ctx = c
	Poser.play(char, s.power .. "RangeHold", { fade = 0.1, legs = false })
	s.hold = Moves.hold(c, s.look)
	if s.pal then s.pal.hide(true) end -- it becomes the great spirit
	c.holding = s.hold
end

function show.tier(char, tier)
	local s = state(char)
	if s.hold then s.hold.tier(tier) end
end

-- one hit of the melee combo
function show.melee(char, step, dir, rate)
	local s = state(char)
	local hit = s.power and Config.Combo[s.power][step]
	local c = hit and context(char, s.power, dir, rate)
	if not c then return end
	dropHold(s)
	s.ctx = c
	Poser.play(char, s.power .. "Combo" .. step, { fade = 0.05, out = 0.14, rate = c.rate, free = hit.chain })
	if s.pal then s.pal.hide(hit.length / c.rate + 0.35) end
	Moves.melee(c, step)
end

function show.death(char, power)
	local s = state(char)

	dropHold(s)
	Defeat.play(char, power)
	show.power(char, "")
end

function show.attack(char, tier, dir, rate, throw)
	local s = state(char)
	if not s.power then return end
	dropHold(s)
	local c = context(char, s.power, dir, rate, throw)
	if not c then return end
	s.ctx = c
	Poser.play(char, s.power .. "Range" .. tier, { fade = 0.05, rate = c.rate })
	if s.pal then s.pal.hide(Config.timing(s.power, "Range", tier, c.rate).length + 0.2) end
	Moves.attack(c, tier)
end

function show.support(char)
	local s = state(char)
	local c = s.power and context(char, s.power)
	if not c then return end
	dropHold(s)
	s.ctx = c
	Poser.play(char, s.power .. "Support", { fade = 0.08, out = 0.2 })
	if s.pal then s.pal.hide(Config.Support[s.power].Length + 0.5) end
	Moves.support(c)
end

-- the ultimate move. far: how far ahead it lands
function show.ultimate(char, dir, far)
	local s = state(char)
	local c = s.power and context(char, s.power, dir)
	if not c then return end
	dropHold(s)
	s.ctx = c
	local move, marks = Config.Ultimate[s.power], Poser.info(s.power .. "Ultimate").marks
	Poser.play(char, s.power .. "Ultimate", { fade = 0.1, out = 0.22 })
	if s.pal then s.pal.hide(move.Length + 0.3) end -- it is the one in the sky now
	if c.mine then Cinematic.play(char, s.power, marks.gather, marks.strike, move.Length, true) end
	Moves.ultimate(c, far, s.look)
end

-- brought down while a power was on: they fall in their own season's way
function show.fell(char, power)
	dropHold(state(char))
	Moves.fell(char, power)
	if char == player.Character then
		local marks = Poser.info(power .. "Fell").marks
		Cinematic.play(char, power, 0, marks.rise, 4.4, "Fell")
	end
	show.power(char, "")
end

-- the support move is on (name of the season, seconds) or over ("")
function show.buff(char, name, time)
	local s = state(char)
	if s.buff then s.buff() s.buff = nil end
	if s.pal then s.pal.proud(name ~= "") end
	if char == player.Character then me.buff, me.buffUntil = name ~= "" and name or nil, os.clock() + time end
	local c = name ~= "" and s.power == name and context(char, name)
	if c then s.buff = Moves.buff(c, time, s.look) end
end

function show.act(char, name)
	if name == "Victory" then
		local s = state(char)
		local c = s.power and context(char, s.power)
		if not c then return end
		Poser.play(char, s.power .. "Victory", { fade = 0.16, out = 0.22, free = 0.05 })
		if s.pal then s.pal.hide(1.9) end
		if c.mine then
			posing = true
			Cinematic.play(char, s.power, 0, 0.4, 2, "Victory")
			task.delay(2, function() posing = false end)
		end
		return Moves.victory(c)
	end
	Poser.play(char, name, { fade = 0.05, out = name == "Dash" and 0.16 or 0.14 })
end

function show.cancel(char)
	local s = state(char)
	dropHold(s)
	Poser.stop(char)
end

-- ================================================================ the local player
local power -- nil or the name of a season: always nil when a character spawns
local busyUntil = 0
local holding -- { kind, t0, tier }: a long range shot being charged
local wanted -- long range button pressed while busy
local combo -- the melee combo: { step, chain, ends }: which hit was last, when the next may start, until when it can go on
local clicked = 0 -- when melee was last pressed: a click during a hit is remembered and becomes the next hit
local pressing = false
local lunge -- the step forward inside an attack
local dash -- { t, dir }
local dashReady = 0
local jumped, airSince = false, 0 -- the second jump is used up; when the feet left the ground
-- the numbers for the power that is on, with the support move counted in
local function stats()
	local char = player.Character
	return Config.now(power, char and char:GetAttribute("Buff"))
end
local function refuse(text, short)
	me.refused, me.text, me.short = os.clock(), text, short
end
local function needs(cost) refuse("Not enough power (needs " .. cost .. ")", true) end
local held -- a speed set by a power, or nil when moving freely

local function mine()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then return char, hum, root end
	return nil
end

local function move(hum, speed)
	held = speed
	if speed then hum.WalkSpeed = speed end
	hum.AutoRotate = speed == nil
	hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, speed == nil)
end

local camera = workspace.CurrentCamera
local aimParams = RaycastParams.new()
aimParams.FilterType = Enum.RaycastFilterType.Exclude
local nearParams = OverlapParams.new()
nearParams.FilterType = Enum.RaycastFilterType.Exclude

-- pointing close to someone counts as pointing at them
local function snap(point, char)
	local best, near = nil, Config.AimHelp
	for _, part in workspace:GetPartBoundsInRadius(point, Config.AimHelp, nearParams) do
		local model = part:FindFirstAncestorOfClass("Model")
		local hum = model and model ~= char and model:FindFirstChildOfClass("Humanoid")
		local r = hum and hum.Health > 0 and model:FindFirstChild("HumanoidRootPart")
		if r then
			local d = (part.Position - point).Magnitude
			if d < near + 3 and (not best or d < near) then best, near = r.Position, d end
		end
	end
	return best or point
end

-- where the player is pointing: the mouse, or the middle of the screen on a controller or phone
local function aim(char, root, beam)
	camera = workspace.CurrentCamera
	local ray
	if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse then
		local m = UserInputService:GetMouseLocation()
		ray = camera:ViewportPointToRay(m.X, m.Y)
	else
		local v = camera.ViewportSize
		ray = camera:ViewportPointToRay(v.X / 2, v.Y * 0.42)
	end
	aimParams.FilterDescendantsInstances = { char, workspace:FindFirstChild("PowerEffects") }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 500, aimParams)
	nearParams.FilterDescendantsInstances = aimParams.FilterDescendantsInstances
	local point = hit and snap(hit.Position, char) or ray.Origin + ray.Direction * 300
	local d = point - (root.Position + Vector3.new(0, 0.5, 0))
	local level = Vector3.new(d.X, 0, d.Z)
	if level.Magnitude < 3 then level = Vector3.new(ray.Direction.X, 0, ray.Direction.Z) d = level end
	if level.Magnitude < 0.01 then return root.CFrame.LookVector end
	-- not steeper than 14 degrees down or 40 up
	local pitch = math.clamp(math.atan2(d.Y, level.Magnitude), math.rad(-14), math.rad(40))
	-- the great beasts stay level over flat ground instead of digging into the floor
	if beam and point.Y > root.Position.Y - 6 then pitch = math.max(pitch, 0) end
	return level.Unit * math.cos(pitch) + Vector3.new(0, math.sin(pitch), 0)
end

local function face(root, dir, k)
	local goal = CFrame.lookAt(root.Position, root.Position + Vector3.new(dir.X, 0, dir.Z))
	root.CFrame = root.CFrame:Lerp(goal, k)
end

local function typing() return UserInputService:GetFocusedTextBox() ~= nil end

-- someone to hit, close by and roughly where the player points
local function closest(char, root, dir, reach)
	local best, least
	nearParams.FilterDescendantsInstances = { char, workspace:FindFirstChild("PowerEffects") }
	for _, part in workspace:GetPartBoundsInRadius(root.Position, reach or Config.ComboHelp, nearParams) do
		local model = part.Name == "HumanoidRootPart" and part.Parent
		local hum = model and model:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 then
			local to = part.Position - root.Position
			local flat = Vector3.new(to.X, 0, to.Z)
			if flat.Magnitude > 0.5 and flat.Unit:Dot(dir) > 0.35 then
				local cost = flat.Magnitude - flat.Unit:Dot(dir) * 6
				if not least or cost < least then best, least = flat, cost end
			end
		end
	end
	return best
end

-- can something new start now? Between two hits of a combo, yes
local function ready()
	local now = os.clock()
	return now >= busyUntil or combo ~= nil and now >= combo.chain
end

local function pressPower(name)
	local char, hum, root = mine()
	if not char or typing() or holding or os.clock() < busyUntil then return end
	combo = nil
	if power == name then
		power, me.power = nil, nil
		busyUntil = os.clock() + 0.3
		show.power(char, "")
		Action:FireServer("power", "")
		return
	end
	power, me.power = name, name
	busyUntil = os.clock() + Config.Charge[name]
	move(hum, 0)
	show.power(char, name)
	Action:FireServer("power", name)
end

-- melee: every click is a hit, and clicks in a row become a combo
local function strike()
	local char, hum, root = mine()
	if not char then return end
	clicked = 0
	if Energy.now(me.energy) < Config.Cost.Melee then
		needs(Config.Cost.Melee)
		return
	end
	local list, now = Config.Combo[power], os.clock()
	local step = combo and now < combo.ends and combo.step % #list + 1 or 1
	local s, rate = list[step], stats().Attack
	local dir = aim(char, root)
	dir = Vector3.new(dir.X, 0, dir.Z).Unit
	local target = closest(char, root, dir)
	if target then dir = target.Unit end
	face(root, dir, 1)
	move(hum, 0)
	combo = { step = step, chain = now + s.chain / rate, ends = now + s.length / rate + Config.ComboKeep }
	busyUntil = combo.chain
	lunge = { t = 0, rate = rate, d = s.lunge, dir = dir }
	Energy.spend(me.energy, Config.Cost.Melee)
	show.melee(char, step, dir, rate)
	Action:FireServer("melee", step, dir)
end

local function pressMelee()
	local char = mine()
	if not char or typing() or holding then return end
	if not power then return refuse("Turn a power on first") end
	pressing = true
	if ready() and not dash then strike() else clicked = os.clock() end
end

local function startHold()
	local char, hum = mine()
	if not char or holding then return end
	if not power then return refuse("Turn a power on first") end
	if not ready() then
		wanted = true
		return
	end
	wanted, combo = nil, nil
	if Energy.best(me.energy, "Range") == 0 then -- can't even pay for a light one
		needs(Config.Cost.Range[1])
		return
	end
	holding = { kind = "Range", t0 = os.clock(), tier = 1 }
	me.holding = holding
	busyUntil = 0
	move(hum, Config.SpeedWhileCharging)
	show.hold(char)
	Action:FireServer("hold")
end

local function release()
	wanted = nil
	if not holding then return end
	local tier = holding.tier
	holding, me.holding = nil, nil
	local char, hum, root = mine()
	if not char then return end
	local dir = aim(char, root, tier == 3)
	face(root, dir, 1)
	move(hum, 0)
	local now = stats()
	busyUntil = os.clock() + Config.timing(power, "Range", tier, now.Attack).length * 0.86
	Energy.spend(me.energy, Config.Cost.Range[tier])
	show.attack(char, tier, dir, now.Attack, now.Throw)
	Action:FireServer("attack", tier, dir)
end

local wasBusy = false
RunService.PreSimulation:Connect(function(dt)
	local char, hum, root = mine()
	if not char then return end
	if posing and (hum.MoveDirection.Magnitude > 0.1 or holding or dash or lunge or os.clock() < busyUntil or hum.FloorMaterial == Enum.Material.Air) then
		posing = false
		Cinematic.leave()
	end
	if not held then hum.WalkSpeed += math.clamp(Config.RunSpeed * stats().Move - hum.WalkSpeed, -dt * 90, dt * 90) end
	if hum.FloorMaterial ~= Enum.Material.Air then jumped, airSince = false, os.clock() end
	if holding then
		local t = os.clock() - holding.t0
		local tier = t >= Config.HeavyAt and 3 or t >= Config.MediumAt and 2 or 1
		local most = Energy.best(me.energy, holding.kind)
		if tier > most and most < 3 and holding.short ~= tier then
			holding.short = tier -- held long enough, but the power for it isn't there
			needs(Config.Cost[holding.kind][tier])
		end
		tier = math.max(1, math.min(tier, most))
		if tier > holding.tier then
			holding.tier = tier
			show.tier(char, tier)
			Action:FireServer("tier", tier)
		end
		face(root, aim(char, root), math.min(1, dt * 12))
	end
	if lunge then
		lunge.t += dt * lunge.rate
		if lunge.t > lunge.d[2] then
			root.AssemblyLinearVelocity = Vector3.new(0, root.AssemblyLinearVelocity.Y, 0)
			lunge = nil
		elseif lunge.t > lunge.d[1] then
			local v = lunge.dir * lunge.d[3] * lunge.rate
			-- close enough: plant the feet instead of pushing them away
			local near = closest(char, root, lunge.dir)
			if near and near.Magnitude < 4.2 then v *= 0.1 end
			root.AssemblyLinearVelocity = Vector3.new(v.X, root.AssemblyLinearVelocity.Y, v.Z)
		end
	end
	if dash then -- fast off the mark, easing back into the run
		dash.t += dt
		local u = dash.t / Config.DashTime
		local speed = (u < 0.55 and Config.DashSpeed or Config.DashSpeed + (Config.RunSpeed - Config.DashSpeed) * ((math.min(u, 1) - 0.55) / 0.45)) * stats().Move
		root.AssemblyLinearVelocity = Vector3.new(dash.dir.X * speed, math.min(0, root.AssemblyLinearVelocity.Y) * 0.2, dash.dir.Z * speed)
		if u >= 1 then dash = nil end
	end
	-- a remembered click, or the button still held down, carries the combo on
	if power and not holding and not dash and ready() and (os.clock() - clicked < 0.35 or pressing and combo and os.clock() < combo.ends) then strike() end
	local busy = os.clock() < busyUntil
	if wasBusy and not busy then
		if not holding then move(hum) end
		if wanted then startHold() end
	end
	wasBusy = busy
end)

-- ================================================================ buttons
for _, name in Config.Seasons do
	Inputs:WaitForChild(name).Pressed:Connect(function() pressPower(name) end)
end
Inputs:WaitForChild("Melee").Pressed:Connect(pressMelee)
Inputs.Melee.Released:Connect(function() pressing = false end)
Inputs:WaitForChild("Range").Pressed:Connect(function() if not typing() then startHold() end end)
Inputs.Range.Released:Connect(release)

-- a second, shorter jump in the air with a somersault
local function secondJump()
	local char, hum, root = mine()
	if not char or typing() or jumped or held or holding or os.clock() < busyUntil then return end
	if hum.FloorMaterial ~= Enum.Material.Air or os.clock() - airSince < 0.12 or hum.Sit then return end
	jumped = true
	local v = root.AssemblyLinearVelocity
	local go = hum.MoveDirection * Config.RunSpeed * stats().Move
	root.AssemblyLinearVelocity = Vector3.new(go.Magnitude > 1 and go.X or v.X, Config.SecondJump, go.Magnitude > 1 and go.Z or v.Z)
	hum:ChangeState(Enum.HumanoidStateType.Freefall)
	show.act(char, "Flip")
	Action:FireServer("act", "Flip")
end
Inputs:WaitForChild("Jump").Pressed:Connect(secondJump)
local touchJump = 0
UserInputService.JumpRequest:Connect(function() -- the jump button on a phone
	if UserInputService.PreferredInput ~= Enum.PreferredInput.Touch then return end
	if os.clock() - touchJump > 0.18 then secondJump() end
	touchJump = os.clock()
end)

-- a short burst of speed the way the player is moving, then it has to rest
local function pressDash()
	local char, hum, root = mine()
	if not char or typing() or held or holding or dash or os.clock() < busyUntil or os.clock() < dashReady or hum.Sit then return end
	local dir = hum.MoveDirection.Magnitude > 0.1 and hum.MoveDirection or root.CFrame.LookVector
	dir = Vector3.new(dir.X, 0, dir.Z).Unit
	dashReady = os.clock() + Config.DashCooldown
	dash = { t = 0, dir = dir }
	face(root, dir, 1)
	show.act(char, "Dash")
	Action:FireServer("act", "Dash")
	local hud = player.PlayerGui:FindFirstChild("PowersHud")
	local label = hud and hud:FindFirstChild("Dash", true)
	if label then -- its word stays dim until it can be used again
		label.TextTransparency = 0.6
		task.delay(Config.DashCooldown, function() label.TextTransparency = 0 end)
	end
end
Inputs:WaitForChild("Dash").Pressed:Connect(pressDash)

-- the support move: the server decides if it may be used; this only answers right away when it clearly can not
local function pressSupport()
	local char, hum = mine()
	if not char or typing() or holding or dash or os.clock() < busyUntil then return end
	if not power then return refuse("Turn a power on first") end
	local s = Config.Support[power]
	local rest = (me.restUntil or 0) - os.clock()
	if rest > 0 then return refuse(s.Name .. " is ready in " .. math.ceil(rest) .. " s") end
	if Energy.now(me.energy) < s.Cost then return needs(s.Cost) end
	Energy.spend(me.energy, s.Cost)
	combo, clicked = nil, 0
	me.restUntil = os.clock() + s.Rest
	busyUntil = os.clock() + s.Length
	move(hum, 0)
	show.support(char)
	Action:FireServer("support")
end
Inputs:WaitForChild("Support").Pressed:Connect(pressSupport)

-- the ultimate move
local function pressUltimate()
	local char, hum, root = mine()
	if not char or typing() or holding or dash or os.clock() < busyUntil then return end
	if not power then return refuse("Turn a power on first") end
	local s = Config.Ultimate[power]
	local rest = (me.ultimateUntil or 0) - os.clock()
	if rest > 0 then return refuse(s.Name .. " is ready in " .. math.ceil(rest) .. " s") end
	if Energy.now(me.energy) < s.Cost then return needs(s.Cost) end
	local dir = aim(char, root)
	dir = Vector3.new(dir.X, 0, dir.Z).Unit
	local target = s.Reach > 0 and closest(char, root, dir, s.Reach)
	if target then dir = target.Unit end
	local far = target and math.min(target.Magnitude, s.Reach) or s.Ahead
	Energy.spend(me.energy, s.Cost)
	combo, clicked = nil, 0
	me.ultimateUntil = os.clock() + s.Rest
	busyUntil = os.clock() + s.Length
	face(root, dir, 1)
	move(hum, 0)
	show.ultimate(char, dir, far)
	Action:FireServer("ultimate", dir, far)
end
Inputs:WaitForChild("Ultimate").Pressed:Connect(pressUltimate)

-- someone was brought down: if the player then does nothing for a moment, they stand tall and the guardian shows itself
local lastWin = 0
local function won()
	lastWin = os.clock()
	local this = lastWin
	task.delay(0.75, function()
		for _ = 1, 8 do -- lets the attack finish first
			if os.clock() >= busyUntil then break end
			task.wait(0.2)
		end
		local char, hum, root = mine()
		if this ~= lastWin or not char or not power or holding or dash or held or pressing or os.clock() < busyUntil then return end
		if hum.MoveDirection.Magnitude > 0.1 or hum.FloorMaterial == Enum.Material.Air or os.clock() - clicked < 0.5 then return end
		show.act(char, "Victory")
		Action:FireServer("act", "Victory")
	end)
end

local function spawned(char)
	power, holding, wanted, lunge, dash, busyUntil, wasBusy, held = nil, nil, nil, nil, nil, 0, false, nil
	combo, clicked, pressing = nil, 0, false
	me.power, me.holding, me.buff, me.energy = nil, nil, nil, Energy.new()
	Cinematic.stop()
	local hum = char:WaitForChild("Humanoid")
	Poser.moves(char)
	hum.WalkSpeed = Config.RunSpeed
	hum.Died:Connect(function()
		if not char:GetAttribute("Falling") then Cinematic.stop() end
		holding, wanted, lunge, dash, power, combo = nil, nil, nil, nil, nil, nil
		me.power, me.holding = nil, nil
		show.cancel(char)
		show.power(char, "")
	end)
end
player.CharacterAdded:Connect(spawned)
if player.Character then spawned(player.Character) end

-- ================================================================ other players
Action.OnClientEvent:Connect(function(what, char, ...)
	if what == "knock" then
		local _, _, root = mine()
		if root then root.AssemblyLinearVelocity = char end
	elseif what == "energy" then -- the server's count wins
		if math.abs(char - me.energy.value) > 1 and me.energy.spent > 0 then me.energy.value = char end
	elseif what == "rest" then
		me.restUntil = os.clock() + char
	elseif what == "ultimaterest" then
		me.ultimateUntil = os.clock() + char
	elseif what == "won" then
		won()
	elseif what == "hit" then
		if char and char.Parent then Moves.hit(char, ...) end
	elseif char and char.Parent and show[what] then
		show[what](char, ...)
	end
end)

local function watch(other)
	if other == player then return end
	local function look(char)
		Poser.moves(char)
		local p = char:GetAttribute("Power")
		if p and p ~= "" and char:WaitForChild("HumanoidRootPart", 10) then lightAura(char, p) end
	end
	other.CharacterAdded:Connect(look)
	if other.Character then task.spawn(look, other.Character) end
end
Players.PlayerAdded:Connect(watch)
for _, p in Players:GetPlayers() do watch(p) end
