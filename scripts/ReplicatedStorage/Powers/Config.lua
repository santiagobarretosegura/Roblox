-- Every number worth changing lives here.
local rgb = Color3.fromRGB

local Config = {
	-- how long the long range button must be held for a medium or heavy shot
	MediumAt = 0.4, -- seconds
	HeavyAt = 1.1,

	-- power: every attack and the support move spend from the same bar. Transforming is free.
	MaxPower = 100,
	Cost = {
		Melee = 6, -- each hit of the combo
		Range = { 8, 20, 42 }, -- light, medium, heavy
		-- the support move's price is with the support moves, below
	},
	PowerDelay = 1.2, -- seconds after an attack before power starts coming back
	PowerPerSecond = 16, -- how fast it comes back after that

	-- what makes each power different. 1 is normal; 1.2 is 20% more, 0.8 is 20% less.
	--   Health: the health bar's size      Defense: the share of every hit that is blocked (0.2 = 20%)
	--   Damage: how hard attacks hit       Attack: how fast attacks are          Move: how fast they run and dash
	--   Throw: how fast thrown attacks fly
	--   Heal: health that comes back every second, once HealDelay seconds have passed without being hit
	--   Drain: the share of damage dealt that comes back as health
	-- Spring (air) is the opposite of Autumn (earth); Summer (fire) is the opposite of Winter (water).
	Stats = {
		None = { Health = 100, Defense = 0, Damage = 1, Attack = 1, Move = 1, Throw = 1, Heal = 1, Drain = 0 },
		Spring = { Health = 85, Defense = 0, Damage = 1.05, Attack = 1.25, Move = 1.2, Throw = 1.25, Heal = 1, Drain = 0 },
		Summer = { Health = 100, Defense = 0, Damage = 1.35, Attack = 1.1, Move = 1.08, Throw = 1.1, Heal = 0.4, Drain = 0 },
		Fall = { Health = 160, Defense = 0.15, Damage = 1, Attack = 0.82, Move = 0.86, Throw = 0.85, Heal = 1.5, Drain = 0 },
		Winter = { Health = 130, Defense = 0.08, Damage = 0.75, Attack = 0.94, Move = 0.95, Throw = 0.95, Heal = 3.5, Drain = 0.12 },
	},
	HealDelay = 4,

	-- the support move: one for each power, paid for from the power bar. Only one can be on at a time, and after using it
	-- there is a rest that all four share, so changing power never gives a second one.
	--   Cost: power it spends
	--   At: when it takes effect, and Length: how long the player stands still for it (these match the Blender animations)
	--   Time: how long it lasts      Rest: seconds from using it until it can be used again (always longer than Time)
	--   Damage, Attack, Move: multiply the numbers above      Defense: added to the one above (MostDefense is the limit)
	--   Heal: extra health every second      Now: health given at once      Team: teammates this close get Now too
	Support = {
		Spring = { Cost = 40, Name = "Dragon's Might", Says = "faster and stronger", At = 0.32, Length = 0.8, Time = 8, Rest = 14, Damage = 1.12, Attack = 1.2, Move = 1.25 },
		Summer = { Cost = 40, Name = "Flame Aura", Says = "stronger and faster", At = 0.42, Length = 0.95, Time = 8, Rest = 15, Damage = 1.3, Attack = 1.12, Move = 1.1 },
		Fall = { Cost = 40, Name = "Tiger's Resolve", Says = "tougher and healing", At = 0.55, Length = 1.15, Time = 9, Rest = 16, Defense = 0.35, Heal = 3 },
		Winter = { Cost = 40, Name = "Tortoise's Shell", Says = "healing and tougher", At = 0.65, Length = 1.3, Time = 9, Rest = 16, Defense = 0.17, Heal = 5, Now = 20, Team = 18 },
	},
	MostDefense = 0.6,

	-- the ultimate move: one for each power. All four share one rest, like the support move.
	--   Cost: power it spends     Rest: seconds until it can be used again     Length: how long the player stands still for it
	--   Damage: all hits together     Hits: when each one lands, in seconds (they match the Blender animations)
	--   Ahead: how far in front it lands when nobody is there     Reach: the furthest someone can be aimed at; 0 = around the player
	--   Radius: how wide it hits     Push: knockback of the last hit
	Ultimate = {
		Spring = { Cost = 80, Rest = 30, Length = 3, Name = "Azure Ascension", Damage = 68, Hits = { 1.95, 2.15, 2.35 }, Ahead = 14, Reach = 34, Radius = 13, Push = 70 },
		Summer = { Cost = 80, Rest = 30, Length = 2.9, Name = "Phoenix Rebirth", Damage = 72, Hits = { 1.95, 2.2, 2.45 }, Ahead = 14, Reach = 34, Radius = 13, Push = 74 },
		Fall = { Cost = 80, Rest = 30, Length = 3.1, Name = "Thousand Claw Strike", Damage = 76, Hits = { 1.24, 1.44, 1.64, 1.82, 2.3 }, Ahead = 9, Reach = 12, Radius = 13, Push = 85 },
		Winter = { Cost = 80, Rest = 30, Length = 3.1, Name = "Eternal Serpent", Damage = 72, Hits = { 1.86, 2.2, 2.6 }, Ahead = 0, Reach = 0, Radius = 20, Push = 74 },
	},

	-- moving around, in studs a second
	RunSpeed = 26,
	SpeedWhileCharging = 9, -- while an attack button is held
	SecondJump = 40, -- how hard the second jump pushes up (the first one is about 53)
	DashSpeed = 92,
	DashTime = 0.24, -- seconds
	DashCooldown = 1.4,

	-- damage to anything with a Humanoid
	Damage = {
		Melee = 20, -- every hit of the combo
		Range = { 8, 18, 42 }, -- light, medium, heavy
	},
	Knockback = { 22, 42, 70 },

	Range = { 130, 120, 78 }, -- how far each long range attack reaches, in studs
	Speed = { 125, 85, 0 }, -- how fast the thrown ones fly
	Blast = { 5, 12, 0 }, -- how wide they explode
	AimHelp = 5, -- pointing this close to someone (in studs) aims at them; 0 turns it off
	Width = { 0.8, 1.8, 0 }, -- how close they must pass to hit someone directly

	Seasons = { "Spring", "Summer", "Fall", "Winter" }, -- keys 1, 2, 3, 4
	Names = { Spring = "Spring", Summer = "Summer", Fall = "Autumn", Winter = "Winter" }, -- the words players see
	Guardian = { Spring = "Azure Dragon", Summer = "Vermilion Bird", Fall = "White Tiger", Winter = "Black Tortoise" },
	Beast = { Summer = "Phoenix", Fall = "Tiger", Winter = "Tortoise", Spring = "Dragon" },

	-- the guardian's spirit that circles the player
	Companion = {
		On = false,
		Size = { Spring = 0.27, Summer = 0.25, Fall = 0.44, Winter = 0.3 },
		Wide = { Spring = 4.6, Summer = 5.2, Fall = 5.4, Winter = 5 }, -- how far from the player it circles, in studs
		Turn = { Spring = 1.45, Summer = 1.25, Fall = 0.95, Winter = 0.6 }, -- how fast (about 6 is once around every second)
		Pose = { 6, 10 }, -- seconds between poses and passes
	},


	-- when each attack lands and ends, in seconds, before Attack speed (these match the Blender animations)
	Charge = { Summer = 3.4, Fall = 3.25, Winter = 3.31, Spring = 3.37 },
	Timing = {
		SummerRange = { { hit = 0.15, length = 0.6 }, { hit = 0.38, length = 1.05 }, { hit = 0.72, stop = 1.7, length = 2.15 } },
		FallRange = { { hit = 0.15, length = 0.6 }, { hit = 0.36, length = 1.05 }, { hit = 0.62, stop = 1.75, length = 2.4, cone = true } },
		WinterRange = { { hit = 0.15, length = 0.6 }, { hit = 0.36, length = 1.0 }, { hit = 0.74, stop = 1.9, length = 2.1 } },
		SpringRange = { { hit = 0.18, length = 0.62 }, { hit = 0.38, length = 1.06 }, { hit = 0.66, stop = 1.9, length = 2.1 } },
	},
	-- impact, stronger for heavier attacks: pose freeze in seconds, camera kick in degrees
	Freeze = { 0.05, 0.08, 0.12 },
	Punch = { 2, 5, 9 },
	-- the melee combo: click to strike, keep clicking to chain. Times are in seconds before Attack speed (they match the Blender animations).
	--   hit: when it lands   chain: when the next strike may start   length: when it is all over
	--   lunge: the step forward { start, end, speed }   ahead, wide: where it reaches, in studs   push: knockback
	--   weight: how big the impact is (1, 2 or 3)
	Combo = {
		Spring = { -- the fastest: five hits, light on the feet
			{ hit = 0.115, chain = 0.25, length = 0.45, lunge = { 0.02, 0.13, 34 }, ahead = 3.6, wide = 5, push = 9, weight = 1 },
			{ hit = 0.115, chain = 0.25, length = 0.45, lunge = { 0.02, 0.13, 34 }, ahead = 3.6, wide = 5, push = 9, weight = 1 },
			{ hit = 0.173, chain = 0.4, length = 0.74, lunge = { 0.06, 0.2, 18 }, ahead = 0.8, wide = 8, push = 10, weight = 2 },
			{ hit = 0.17, chain = 0.42, length = 0.66, lunge = { 0.05, 0.2, 26 }, ahead = 3.2, wide = 6, push = 12, weight = 2 },
			{ hit = 0.24, chain = 0.76, length = 0.86, lunge = { 0.12, 0.26, 42 }, ahead = 5.5, wide = 7.5, push = 58, weight = 3 },
		},
		Summer = { -- wings, then talons: five hits, the hardest
			{ hit = 0.11, chain = 0.29, length = 0.6, lunge = { 0.02, 0.14, 36 }, ahead = 3.8, wide = 5.2, push = 9, weight = 1 },
			{ hit = 0.11, chain = 0.29, length = 0.6, lunge = { 0.02, 0.14, 36 }, ahead = 3.8, wide = 5.2, push = 9, weight = 1 },
			{ hit = 0.152, chain = 0.36, length = 0.51, lunge = { 0.05, 0.16, 32 }, ahead = 3.4, wide = 6, push = 12, weight = 2 },
			{ hit = 0.178, chain = 0.54, length = 0.78, lunge = { 0.08, 0.22, 20 }, ahead = 4, wide = 6.2, push = 14, weight = 2 },
			{ hit = 0.36, chain = 0.84, length = 0.96, lunge = { 0.08, 0.36, 24 }, ahead = 4.5, wide = 9, push = 62, weight = 3 },
		},
		Fall = { -- the slowest and heaviest: four hits, all shoulders and claws
			{ hit = 0.124, chain = 0.36, length = 0.59, lunge = { 0.02, 0.14, 38 }, ahead = 3.8, wide = 5.8, push = 11, weight = 1 },
			{ hit = 0.124, chain = 0.36, length = 0.59, lunge = { 0.02, 0.14, 38 }, ahead = 3.8, wide = 5.8, push = 11, weight = 1 },
			{ hit = 0.2, chain = 0.5, length = 0.76, lunge = { 0.1, 0.24, 30 }, ahead = 4.6, wide = 6.4, push = 14, weight = 2 },
			{ hit = 0.38, chain = 0.98, length = 1.1, lunge = { 0.08, 0.38, 26 }, ahead = 4.5, wide = 10.5, push = 72, weight = 3 },
		},
		Winter = { -- one long flowing circle: four hits
			{ hit = 0.14, chain = 0.34, length = 0.57, lunge = { 0.05, 0.15, 30 }, ahead = 4.4, wide = 5.2, push = 9, weight = 1 },
			{ hit = 0.2, chain = 0.42, length = 0.72, lunge = { 0.06, 0.2, 24 }, ahead = 3, wide = 6.4, push = 10, weight = 1 },
			{ hit = 0.22, chain = 0.48, length = 0.8, lunge = { 0.1, 0.24, 14 }, ahead = 0.8, wide = 8.4, push = 12, weight = 2 },
			{ hit = 0.34, chain = 0.9, length = 1.02, lunge = { 0.2, 0.36, 30 }, ahead = 7, wide = 8.5, push = 60, weight = 3 },
		},
	},
	ComboKeep = 0.45, -- seconds after a strike ends in which the next click still carries the combo on
	ComboHelp = 13, -- an enemy this close, roughly where the player points, is turned towards
	-- the aura: a line that follows the real outline of the head, hair, body and clothes, two glowing layers just off the skin, and licks of light
	Aura = { Line = 0, Glow = 0.1, GlowSeen = 0.22, Veil = 0.22, VeilSeen = 0.2, Wisps = 1, Sash = true, Shade = 0.6, Rings = false, Licks = false }, -- Licks: the small flames on the floor around the feet while standing still; Rings: the glowing circle on the ground under the player; Shade: how dark the body turns against its own light (0..1); Line: how see-through (0..1); Glow, Veil: how far the two layers stand off, in studs; Seen: how strong (0..1); Wisps: how many licks of light; Sash: the silk at the shoulders


	-- while a power is on, the player's own screen turns to a misty night so the light stands out. Clock: the hour, Light: how strong the moon is, Stone: the plain Baseplate looks like dark wet stone (only on the player's own screen)
	Mood = { On = true, Stone = true, Clock = 18.35, Light = 1.8, Into = 1.2, Back = 1.6 },

	-- hot: brightest   main: the season's color   deep: its shade   odd: the accent   line and glow: the aura
	Colors = {
		-- vermilion, orange, warm gold
		Summer = { hot = rgb(255, 220, 138), main = rgb(255, 78, 26), deep = rgb(206, 26, 10), dark = rgb(26, 5, 3), odd = rgb(255, 158, 34), smoke = rgb(58, 38, 34), light = rgb(255, 112, 44), line = rgb(255, 58, 14), glow = rgb(255, 168, 48) },
		-- ivory, amber, bronze
		Fall = { hot = rgb(255, 246, 222), main = rgb(238, 164, 60), deep = rgb(146, 88, 38), dark = rgb(46, 28, 14), odd = rgb(244, 232, 208), smoke = rgb(206, 184, 150), light = rgb(255, 204, 124), line = rgb(255, 240, 210), glow = rgb(226, 146, 48) },
		-- deep navy, icy cyan, muted silver
		Winter = { hot = rgb(224, 246, 255), main = rgb(74, 190, 238), deep = rgb(20, 54, 140), dark = rgb(6, 14, 44), odd = rgb(196, 208, 224), smoke = rgb(192, 208, 226), light = rgb(120, 200, 255), line = rgb(120, 226, 255), glow = rgb(34, 78, 184) },
		-- jade, teal, soft gold
		Spring = { hot = rgb(246, 250, 204), main = rgb(38, 196, 128), deep = rgb(8, 122, 116), dark = rgb(6, 42, 40), odd = rgb(240, 206, 112), smoke = rgb(188, 232, 214), light = rgb(122, 238, 190), line = rgb(30, 206, 140), glow = rgb(60, 208, 200) },
	},
}

-- the numbers a power has right now. buff: the name of the season whose support move is on, or nil
function Config.now(power, buff)
	local s = table.clone(Config.Stats[power or "None"])
	local b = buff and buff == power and Config.Support[buff]
	if b then
		s.Damage *= b.Damage or 1
		s.Attack *= b.Attack or 1
		s.Move *= b.Move or 1
		s.Heal += b.Heal or 0
		s.Defense += b.Defense or 0
	end
	s.Defense = math.min(s.Defense, Config.MostDefense)
	return s
end

-- an attack's timing at some attack speed
function Config.timing(power, kind, tier, rate)
	local t = {}
	for k, v in Config.Timing[power .. kind][tier] do t[k] = typeof(v) == "number" and v / rate or v end
	return t
end

return Config
