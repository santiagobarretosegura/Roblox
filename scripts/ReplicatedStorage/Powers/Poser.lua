-- Plays the animations made in Blender on a character's joints.
-- Each module in Anims holds one animation: 60 poses a second, 15 joints.
local RunService = game:GetService("RunService")
local EncodingService = game:GetService("EncodingService")

local JOINTS = { "Root", "Waist", "Neck", "LeftShoulder", "LeftElbow", "LeftWrist", "RightShoulder", "RightElbow", "RightWrist", "LeftHip", "LeftKnee", "LeftAnkle", "RightHip", "RightKnee", "RightAnkle" }
local LEGS = { Root = true, LeftHip = true, LeftKnee = true, LeftAnkle = true, RightHip = true, RightKnee = true, RightAnkle = true }
local VALUES = #JOINTS * 4 + 3

-- in the slow, ceremonial moves the arms and head trail a little behind the body, like sleeves in water (how fast each one catches up)
local TRAIL = { [2] = 26, [3] = 15, [4] = 24, [5] = 17, [6] = 9, [7] = 24, [8] = 17, [9] = 9 }
local SLOW = { Charge = true, Support = true, Ultimate = true, Victory = true, Fell = true }

local Poser = {}
local cache = {}
local actors = {} -- [character] = state

local function load(name)
	local a = cache[name]
	if a == nil then
		local module = script.Parent.Anims:FindFirstChild(name)
		if not module then
			cache[name] = false
			return false
		end
		local d = require(module)
		local raw = EncodingService:Base64Decode(buffer.fromstring(d.data))
		local frames = table.create(d.frames)
		local at = 0
		for f = 1, d.frames do
			local pose = table.create(#JOINTS)
			local rootAt = at + #JOINTS * 8
			local function read(o) return buffer.readi16(raw, o) end
			for j = 1, #JOINTS do
				local o = at + (j - 1) * 8
				local x, y, z = 0, 0, 0
				if j == 1 then
					x, y, z = read(rootAt) / 4096, read(rootAt + 2) / 4096, read(rootAt + 4) / 4096
				end
				pose[j] = CFrame.new(x, y, z, read(o) / 32767, read(o + 2) / 32767, read(o + 4) / 32767, read(o + 6) / 32767)
			end
			frames[f] = pose
			at += VALUES * 2
		end
		a = { frames = frames, length = d.length, fps = d.fps, marks = d.marks, loop = d.loop }
		cache[name] = a
	end
	return a
end

function Poser.info(name)
	return load(name) or { length = 1, marks = {}, frames = {}, fps = 60 }
end

local function joints(character)
	local found = {}
	for _, d in character:GetDescendants() do
		if d:IsA("AnimationConstraint") or d:IsA("Motor6D") then
			local i = table.find(JOINTS, d.Name)
			if i then found[i] = d end
		end
	end
	return found
end

local function sample(anim, t, i)
	local x = math.clamp(t * anim.fps, 0, #anim.frames - 1)
	local f = math.floor(x)
	local a = anim.frames[f + 1][i]
	local b = anim.frames[math.min(f + 2, #anim.frames)][i]
	return a:Lerp(b, x - f)
end

-- options: rate (1 = normal speed), fade (seconds to blend in), out (seconds to blend back to normal), legs (false = keep walking legs when moving)
function Poser.play(character, name, options)
	local anim = load(name)
	if not anim then return end
	local s = actors[character]
	if s and s.stay then return end -- defeated: nothing else moves it any more
	if not s then
		s = { joints = joints(character), last = {}, weight = 0, leg = 1 }
		actors[character] = s
	end
	options = options or {}
	s.from = s.weight > 0.01 and table.clone(s.last) or nil
	s.anim, s.t, s.name = anim, 0, name
	s.slow = SLOW[name:match("%u%l+$")]
	s.fade, s.sinceStart = options.fade or 0.08, 0
	s.out = options.out or 0.18
	s.rate = options.rate or 1
	s.freeLegs = options.legs == false
	s.free = options.free -- from this moment (seconds) running takes over
	s.stay = options.stay -- holds the last pose for good
	s.stopping = false
	if not s.freeLegs then s.leg = math.max(s.leg, 0.35) end
end

function Poser.stop(character)
	local s = actors[character]
	if s and not s.stay then s.stopping = true end
end

-- holds the pose for a moment when a hit lands, so it feels heavy
function Poser.freeze(character, seconds)
	local s = actors[character]
	if s then s.frozen = math.max(s.frozen or 0, seconds) end
end

-- ================================================================ running, jumping, falling
-- Plays under everything else. How fast the character really moves sets how fast the steps go,
-- so the feet stay planted. Moving backwards plays it backwards; sideways turns the hips.
local movers = {}
local floorCheck = RaycastParams.new()
floorCheck.FilterType = Enum.RaycastFilterType.Exclude

function Poser.moves(character)
	if movers[character] then return end
	movers[character] = { phase = 0, weight = 0, air = 0, airTime = 0, fall = 0, twist = 0, lean = 0, landed = true, mine = character == game:GetService("Players").LocalPlayer.Character }
end

local function near(a, b, dt, speed) return a + (b - a) * (1 - math.exp(-dt * speed)) end

local function onGround(character, s, hum, root, v)
	if hum.Sit or hum.PlatformStand or hum.Health <= 0 then return true end
	if s.mine then return hum.FloorMaterial ~= Enum.Material.Air end
	if v.Y > 12 then return false end
	floorCheck.FilterDescendantsInstances = { character, workspace:FindFirstChild("PowerEffects") }
	return workspace:Raycast(root.Position, Vector3.new(0, -root.Size.Y / 2 - hum.HipHeight - 0.9, 0), floorCheck) ~= nil
end

local function stride(character, s, dt)
	local root = character:FindFirstChild("HumanoidRootPart")
	local hum = character:FindFirstChildOfClass("Humanoid")
	if not root or not hum then return end
	if not s.joints or not s.joints[1] or not s.joints[1].Parent then
		s.joints = joints(character)
		if not s.joints[1] then return end
	end
	local v = root.AssemblyLinearVelocity
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	local alive = hum.Health > 0 and not hum.Sit and not hum.PlatformStand
	local grounded = onGround(character, s, hum, root, v)

	-- in the air: a springy take-off, then a loose glide down
	if grounded then
		if not s.landed then
			s.landed = true
			if s.airTime > 0.22 and alive and not actors[character] then Poser.play(character, "Land", { fade = 0.05, out = 0.16, legs = false }) end
		end
		s.airTime = 0
	else
		s.airTime += dt
		if s.airTime > 0.05 then s.landed = false end
	end
	s.air = near(s.air, not grounded and alive and s.airTime > 0.04 and 1 or 0, dt, grounded and 22 or 20)
	s.fall = near(s.fall, v.Y < 4 and 1 or 0, dt, 7)

	s.weight = near(s.weight, grounded and alive and math.clamp((speed - 0.5) / 5, 0, 1) or 0, dt, grounded and 13 or 18)
	-- which way the legs go, compared with where the body looks
	local side = 0
	local back = false
	if speed > 1 then
		local l = root.CFrame:VectorToObjectSpace(v)
		side = math.atan2(-l.X, -l.Z)
		if math.abs(side) > 1.9 then
			back = true
			side -= math.sign(side) * math.pi
		end
	end
	s.twist = near(s.twist, math.clamp(side, -1.1, 1.1), dt, 10)
	-- leaning into turns
	local _, yaw = root.CFrame:ToOrientation()
	local rate = s.yaw and (yaw - s.yaw + math.pi) % (2 * math.pi) - math.pi or 0
	s.yaw = yaw
	s.lean = near(s.lean, math.clamp(rate / math.max(dt, 0.001) * speed * 0.0028, -0.28, 0.28), dt, 8)
	local run, walk, jump, fall = load("Run"), load("Walk"), load("Jump"), load("Fall")
	if not run or not walk or not jump or not fall then return end
	-- walking and running share one rhythm. How far one full cycle carries the body is known for both,
	-- so the steps are counted from the ground really covered: the planted foot can't slide
	s.gait = near(s.gait or 0, math.clamp((speed - walk.marks.speed) / (run.marks.speed - walk.marks.speed) * 1.15, 0, 1), dt, 9)
	if s.weight > 0.005 then
		local cycle = walk.marks.speed * walk.length * (1 - s.gait) + run.marks.speed * run.length * s.gait
		s.phase = (s.phase + dt * math.max(speed, 1.5) / cycle * (back and -1 or 1)) % 1
	end
	for i, joint in s.joints do
		if s.weight > 0.005 then
			local pose = s.gait > 0.99 and sample(run, s.phase * run.length, i) or s.gait < 0.01 and sample(walk, s.phase * walk.length, i)
				or sample(walk, s.phase * walk.length, i):Lerp(sample(run, s.phase * run.length, i), s.gait)
			if i == 1 then pose = CFrame.Angles(0, s.twist * 0.8, 0) * CFrame.Angles(0, 0, s.lean) * pose
			elseif i == 2 then pose = CFrame.Angles(0, -s.twist * 0.7, 0) * pose end
			joint.Transform = joint.Transform:Lerp(pose, s.weight)
		end
		if s.air > 0.005 then
			local pose = sample(jump, s.airTime, i):Lerp(sample(fall, s.airTime % fall.length, i), s.fall)
			if i == 1 then pose = CFrame.Angles(0, 0, s.lean) * pose end
			joint.Transform = joint.Transform:Lerp(pose, s.air)
		end
	end
end
RunService.PreSimulation:Connect(function(step)
	for character, s in movers do
		if character.Parent then stride(character, s, step) else movers[character] = nil end
	end
	for character, s in actors do
		local dt = step
		if s.frozen and s.frozen > 0 then
			s.frozen -= step
			dt = step * 0.06
		end
		if not character.Parent then
			actors[character] = nil
			continue
		end
		s.t += dt * s.rate
		s.sinceStart += dt
		local anim = s.anim
		if anim.loop then
			local a, b = anim.loop[1], anim.loop[2]
			if s.t > b then s.t = a + (s.t - b) % (b - a) end
		elseif s.t >= anim.length then
			if s.stay then s.t = anim.length else s.stopping = true end
		elseif s.free and s.t > s.free then
			local root = character:FindFirstChild("HumanoidRootPart")
			local v = root and root.AssemblyLinearVelocity or Vector3.zero
			if Vector3.new(v.X, 0, v.Z).Magnitude > 7 then s.stopping = true end
		end
		if s.stopping then
			s.weight -= dt / s.out
			if s.weight <= 0 then
				actors[character] = nil
				continue
			end
		else
			s.weight = math.min(1, s.weight + dt / math.max(s.fade, 0.001))
		end
		local legGoal = 1
		if s.freeLegs then
			local root = character:FindFirstChild("HumanoidRootPart")
			local v = root and root.AssemblyLinearVelocity or Vector3.zero
			legGoal = 1 - math.clamp(Vector3.new(v.X, 0, v.Z).Magnitude / 3, 0, 1)
		end
		s.leg += (legGoal - s.leg) * math.min(1, dt * 12)
		local mix = s.from and math.clamp(s.sinceStart / math.max(s.fade, 0.001), 0, 1) or 1
		local w = s.weight * s.weight * (3 - 2 * s.weight)
		for i, joint in s.joints do
			local pose = sample(anim, s.t, i)
			if mix < 1 and s.from[i] then pose = s.from[i]:Lerp(pose, mix) end
			if s.slow and s.last[i] and TRAIL[i] then pose = s.last[i]:Lerp(pose, 1 - math.exp(-dt * TRAIL[i])) end
			s.last[i] = pose
			local k = LEGS[JOINTS[i]] and w * s.leg or w
			if k > 0.001 then joint.Transform = joint.Transform:Lerp(pose, k) end
		end
	end
end)

return Poser
