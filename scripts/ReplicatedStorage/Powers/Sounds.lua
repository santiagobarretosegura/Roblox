-- Plays the sounds in SoundList, either somewhere in the world or straight to the player's ears.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")
local List = require(script.Parent.SoundList)

local Sounds = {}
local r = Random.new()
-- SoundService.DefaultListenerLocation is set to Character in Studio: scripts aren't allowed to change it

local out = Instance.new("AudioDeviceOutput")
out.Name, out.Parent = "PowerSounds", SoundService

local function asset(id) return typeof(id) == "number" and "rbxassetid://" .. id or id end
local function wire(from, to)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance, w.Parent = from, to, to
end

-- where: a position in the world, or nil for the player's own ears. size: 1 normal; bigger is louder and deeper
function Sounds.play(layers, where, size, pitch)
	size = size or 1
	for _, layer in layers do
		task.delay(layer[4] or 0, function()
			local player = Instance.new("AudioPlayer")
			player.Asset = asset(layer[1])
			player.Volume = layer[2] * math.clamp(0.55 + 0.45 * size, 0.4, 1.6)
			player.PlaybackSpeed = layer[3] * r:NextNumber(0.95, 1.05) * math.clamp(1.12 - 0.12 * size, 0.75, 1.15) * (pitch or 1)
			local host = player
			if where then
				host = Instance.new("Attachment")
				host.Position = where
				local emitter = Instance.new("AudioEmitter")
				emitter:SetDistanceAttenuation({ [0] = 1, [20] = 1, [70] = 0.5, [200] = 0 })
				emitter.Parent, player.Parent, host.Parent = host, host, workspace.Terrain
				wire(player, emitter)
			else
				player.Parent = SoundService
				wire(player, out)
			end
			player.Ended:Once(function() host:Destroy() end)
			task.delay(12, host.Destroy, host)
			if layer[5] then -- only a short piece of a longer recording: from this second, this long, dying away softly
				player.TimePosition = layer[5]
				local ring = layer[6] / player.PlaybackSpeed
				TweenService:Create(player, TweenInfo.new(ring * 0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.In, 0, false, ring * 0.5), { Volume = 0 }):Play()
				task.delay(ring + 0.05, host.Destroy, host)
			end
			player:Play()
		end)
	end
end

function Sounds.season(season, cue, where, size, pitch)
	local set = List[season]
	if set and set[cue] then Sounds.play(set[cue], where, size, pitch) end
end

function Sounds.mine(name) Sounds.play(List[name]) end
function Sounds.at(name, where, size) Sounds.play(List[name], where, size) end

function Sounds.warm()
	local all, seen = {}, {}
	local function look(t)
		if typeof(t[1]) ~= "table" and t[1] ~= nil then
			if not seen[t[1]] then
				seen[t[1]] = true
				local p = Instance.new("AudioPlayer")
				p.Asset = asset(t[1])
				table.insert(all, p)
			end
		else
			for _, x in t do look(x) end
		end
	end
	look(List)
	ContentProvider:PreloadAsync(all)
	for _, p in all do p:Destroy() end
end

return Sounds