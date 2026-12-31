-- Every sound, and when it plays. Swap a number to change a sound; volume and speed (lower = deeper) are easy to tune.
-- All from Roblox's free Creator Store. Each line: { sound id, volume, speed, delay in seconds, start second and length for a piece of a longer recording }
local Fire = { whoosh = 9114446852, roar = 9114446277, burst = 9114444052, sweep = 9114444008, sheet = 9114438764 }
local Tiger = { roar = 9120048719, long = 9120048710, big = 9120047949, short = 9120047974, hiss = 9120049821 }
local Water = { splash = 9120585252, slap = 9120585530, surge = 9120607126, wave = 9120611452, thunk = 9119476512 }
local Stone = { grind = 9118691819, drop = 9118588165 }
local Air = { rush = 9113080188, rush2 = 9113080104, rush3 = 9113079775, swish = 9126045894, swish2 = 9126047023, spirits = 9119467149 }
local Gong = { deep = 9125585534, hit = 9114630450 }
local Chime, Bells, Bubbles, Ice = 9119447936, 9120749869, 9125409816, 128311496712982
local Drum, Rubble, Slam = 119225766119018, 102757491685632, 89594750263139
local Bird, Wings, Snake, Growl, Punch = 133423182233493, 9125739054, 95722591785076, 9113971531, 91731770085593
local Flute, Crash, Conch = 9119035413, 9120479831, 9113888382
-- old Chinese instruments: a guzheng (plucked silk strings) and a bamboo flute, cut into short pieces. zither(piece, volume, speed, delay)
local Strings, Bamboo, Temple = 1837116223, 90328649066652, 9125597120
local PIECES = { pluck = { 0.5, 1.3 }, run = { 1.75, 2 }, rise = { 3.7, 2.7 }, fall = { 7, 1.8 }, flourish = { 8.7, 1.9 } }
local function zither(piece, volume, speed, wait_) return { Strings, volume, speed, wait_ or 0, PIECES[piece][1], PIECES[piece][2] } end
local function bamboo(volume, speed, wait_) return { Bamboo, volume, speed, wait_ or 0, 0.2, 3 } end
local Ping = "rbxasset://sounds/electronicpingshort.wav"

return {
	-- support: the support move, fade: it runs out. presence: the animal beside the player, now and then.
	-- gather/burst: transforming. hold: pressing the button. tier: a charge level is reached. light/medium/heavy: the swing or launch. impact: it lands. gone: the end of a defeat.
	Summer = { -- bright and forceful: rushing fire, a crying bird, big wings
		swing = { { Fire.whoosh, 0.7, 1.5 } }, -- melee: the arm goes
		strike = { { Fire.burst, 0.5, 1.45 }, { Drum, 0.35, 1.5 } }, -- melee: it lands
		wind = { { Wings, 0.6, 0.9 }, { Fire.whoosh, 0.8, 0.9 } }, -- the last hit of a combo: the leap
		finish = { { Fire.burst, 1.1, 0.85 }, { Drum, 0.8, 0.9 }, { Bird, 0.6, 1.05 }, { Gong.hit, 0.35, 1.1 }, zither("flourish", 0.7, 1.15) }, -- and the landing
		glide = { { Wings, 0.35, 1.2 } }, -- the spirit passes by
		death = { { Fire.roar, 0.9, 0.85 }, { Gong.hit, 0.5, 0.75 } }, -- a defeat begins
		gone = { { Fire.burst, 1.1, 0.75 }, { Bird, 0.9, 0.8 }, { Wings, 0.6, 0.8, 0.1 } }, -- and ends
		gather = { { Fire.sheet, 0.7, 0.8 }, { Wings, 0.35, 0.8, 0.2 }, zither("rise", 0.9, 1.1), { Drum, 0.4, 1, 0.5 }, { Drum, 0.5, 1, 0.9 }, { Drum, 0.6, 1.05, 1.2 } },
		burst = { { Fire.burst, 1.1, 0.7 }, { Bird, 0.9, 0.85, 0.05 }, { Gong.hit, 0.7, 0.9 }, { Drum, 0.8, 0.8 } },
		hold = { { Fire.whoosh, 0.35, 0.8 } },
		tier = { { Fire.whoosh, 0.6, 1.2 } },
		light = { { Fire.whoosh, 0.8, 1.35 } },
		medium = { { Fire.roar, 0.9, 1.1 }, { Bird, 0.45, 1.25 }, zither("pluck", 0.6, 1.3) },
		heavy = { { Fire.sweep, 1, 0.75 }, { Bird, 0.9, 0.95 } },
		impact = { { Fire.burst, 0.9, 1 }, { Water.thunk, 0.6, 1.1 } },
		support = { { Fire.sheet, 0.6, 1.1 }, { Gong.hit, 0.5, 1.25, 0.4 }, { Bird, 0.7, 1.1, 0.42 }, zither("fall", 0.8, 1.2, 0.35) },
		fade = { { Fire.whoosh, 0.35, 0.7 } },
		ultimate = { { Fire.sheet, 0.8, 0.7 }, { Wings, 0.7, 0.7, 0.3 }, { Bird, 1, 0.75, 0.9 }, { Gong.hit, 0.6, 0.8, 1.3 }, zither("rise", 1, 1.05), { Drum, 0.6, 0.9, 1.1 } },
		won = { zither("flourish", 0.9, 1.1, 0.2), { Bird, 0.6, 1 }, { Wings, 0.4, 0.9 }, { Gong.hit, 0.35, 1 } },
		presence = { { Wings, 0.25, 1.1 }, { Bird, 0.16, 1.5, 0.15 } },
	},
	Fall = { -- low and heavy: grinding stone, a drum, a tiger's voice
		swing = { { Air.swish, 0.55, 0.7 }, { Tiger.hiss, 0.3, 1.1 } },
		strike = { { Stone.drop, 0.8, 0.95 }, { Drum, 0.5, 0.95 } },
		wind = { { Tiger.short, 0.8, 0.8 }, { Stone.grind, 0.6, 0.9 } },
		finish = { { Slam, 1.1, 0.75 }, { Drum, 1, 0.6 }, { Tiger.big, 0.8, 0.95 }, { Rubble, 0.6, 0.9, 0.08 }, { Gong.hit, 0.45, 0.65 } },
		glide = { { Growl, 0.2, 1.4 } },
		death = { { Stone.grind, 1, 0.7 }, { Drum, 0.7, 0.6 }, { Drum, 0.7, 0.6, 0.45 } },
		gone = { { Crash, 0.9, 1 }, { Tiger.short, 0.8, 0.85 }, { Drum, 0.9, 0.55 } },
		gather = { { Stone.grind, 0.8, 0.6 }, { Growl, 0.8, 0.8, 0.3 }, { Drum, 0.6, 0.65, 0.2 }, { Drum, 0.6, 0.65, 0.65 }, { Drum, 0.7, 0.65, 1 }, zither("run", 0.8, 0.7) },
		burst = { { Tiger.big, 1.2, 0.9 }, { Slam, 0.9, 0.8 }, { Drum, 0.8, 0.7 }, { Gong.deep, 0.8, 0.7 } },
		hold = { { Stone.grind, 0.4, 0.9 }, { Growl, 0.3, 0.95 } },
		tier = { { Drum, 0.6, 1.1 } },
		light = { { Stone.drop, 0.8, 1.15 }, { Tiger.hiss, 0.35, 0.9 } },
		medium = { { Stone.grind, 0.8, 0.85 }, { Tiger.short, 0.7, 0.95 }, zither("pluck", 0.6, 0.75) },
		heavy = { { Tiger.long, 1.2, 0.85 }, { Stone.grind, 0.9, 0.55 } },
		impact = { { Slam, 0.8, 0.95 }, { Rubble, 0.45, 1, 0.06 }, { Drum, 0.5, 0.8 } },
		support = { { Stone.grind, 0.6, 0.8 }, { Slam, 0.8, 0.8, 0.55 }, { Drum, 0.8, 0.75, 0.55 }, { Growl, 0.7, 0.8, 0.65 }, { Gong.hit, 0.45, 0.75, 0.55 }, zither("fall", 0.7, 0.75, 0.6) },
		fade = { { Stone.drop, 0.4, 0.8 } },
		ultimate = { { Stone.grind, 0.9, 0.5 }, { Tiger.big, 1.1, 0.8, 0.55 }, { Drum, 0.9, 0.6, 0.3 }, { Drum, 0.9, 0.6, 0.75 }, { Gong.deep, 0.7, 0.7, 1.05 }, zither("run", 0.9, 0.7) },
		won = { { Tiger.short, 0.8, 0.8 }, { Drum, 0.7, 0.65 }, zither("flourish", 0.8, 0.75, 0.2) },
		presence = { { Growl, 0.22, 1.25 } },
	},
	Winter = { -- slow and calm: deep water, bubbles, a soft gong, thin ice
		swing = { { Water.surge, 0.4, 1.6 } },
		strike = { { Water.slap, 0.8, 0.9 }, { Water.thunk, 0.45, 0.8 } },
		wind = { { Water.surge, 0.8, 0.95 }, { Conch, 0.3, 0.6 } },
		finish = { { Water.wave, 1.1, 1 }, { Gong.deep, 0.7, 0.75 }, { Water.thunk, 0.8, 0.6 }, zither("fall", 0.6, 0.9) },
		glide = { { Bubbles, 0.3, 0.9 } },
		death = { { Water.surge, 0.9, 0.6 }, { Bubbles, 0.8, 0.6 }, { Gong.deep, 0.5, 0.65 } },
		gone = { { Water.splash, 1, 0.7 }, { Snake, 0.5, 0.8 }, { Bells, 0.4, 0.6, 0.15 } },
		gather = { { Water.surge, 0.7, 0.75 }, { Bubbles, 0.5, 0.8 }, { Snake, 0.4, 0.9, 0.5 }, zither("run", 0.9, 0.85), { Temple, 0.4, 0.7, 0.3 } },
		burst = { { Water.wave, 1, 1.05 }, { Tiger.roar, 0.6, 0.5, 0.05 }, { Gong.deep, 0.9, 0.8 }, { Drum, 0.7, 0.6 } },
		hold = { { Water.surge, 0.3, 1.2 }, { Bubbles, 0.3, 0.9 } },
		tier = { { Ice, 0.4, 1.1 } },
		light = { { Water.slap, 0.7, 1.2 } },
		medium = { { Water.splash, 0.8, 1.05 }, { Snake, 0.45, 1.05 }, zither("pluck", 0.6, 0.9) },
		heavy = { { Water.wave, 1, 1.1 }, { Tiger.roar, 0.6, 0.48 } },
		impact = { { Water.splash, 0.85, 0.95 }, { Water.thunk, 0.7, 0.75 } },
		support = { { Bubbles, 0.6, 0.8 }, { Gong.deep, 0.5, 0.9, 0.6 }, { Bells, 0.45, 0.7, 0.65 }, zither("fall", 0.9, 0.85, 0.2) },
		fade = { { Water.slap, 0.3, 0.8 } },
		ultimate = { { Water.surge, 0.9, 0.55 }, { Conch, 0.7, 0.7, 0.3 }, { Snake, 0.6, 0.8, 0.9 }, { Gong.deep, 0.8, 0.7, 1.2 }, zither("rise", 1, 0.8, 0.1) },
		won = { { Gong.deep, 0.6, 0.9 }, { Water.surge, 0.4, 0.9 }, { Bells, 0.35, 0.8, 0.2 }, zither("run", 0.8, 0.85, 0.3) },
		presence = { { Bubbles, 0.25, 0.8 }, { Snake, 0.12, 1.1, 0.3 } },
	},
	Spring = { -- light and quick: rushing air, chimes, a dragon calling from far away
		swing = { { Air.swish, 0.8, 1.55 } },
		strike = { { Air.rush3, 0.5, 1.7 }, { Water.thunk, 0.4, 1.6 }, { Bells, 0.12, 1.6 } },
		wind = { { Air.swish2, 0.9, 0.9 } },
		finish = { { Air.rush2, 1, 1.15 }, { Tiger.long, 0.6, 0.85 }, { Drum, 0.6, 1.2 }, { Chime, 0.4, 1.2 }, zither("flourish", 0.7, 1.25) },
		glide = { { Air.swish2, 0.22, 0.75 } },
		death = { { Flute, 0.8, 0.9 }, { Air.rush, 0.7, 0.9 } },
		gone = { { Air.rush2, 0.8, 1.2 }, { Chime, 0.6, 0.9 }, { Tiger.long, 0.4, 0.8 } },
		gather = { { Air.spirits, 0.6, 0.9 }, { Chime, 0.35, 1, 0.3 }, bamboo(0.7, 1.05), zither("rise", 0.8, 1) },
		burst = { { Tiger.long, 0.9, 0.72 }, { Air.rush, 0.9, 1 }, { Chime, 0.6, 1.1 }, { Flute, 0.7, 1.05, 0.15 }, { Drum, 0.8, 0.9 } },
		hold = { { Air.swish2, 0.35, 0.8 } },
		tier = { { Bells, 0.35, 1.3 } },
		light = { { Air.swish, 0.9, 1.35 } },
		medium = { { Air.swish2, 0.9, 1.1 }, { Air.rush3, 0.5, 1.4 }, { Tiger.long, 0.5, 1 }, zither("pluck", 0.6, 1.1) },
		heavy = { { Air.rush2, 0.9, 1.05 }, { Tiger.long, 0.9, 0.7 } },
		impact = { { Air.rush3, 0.8, 1.5 }, { Water.thunk, 0.5, 1.4 }, { Bells, 0.25, 1.4 } },
		support = { { Air.rush, 0.6, 1.3 }, { Chime, 0.6, 1.2, 0.3 }, { Tiger.long, 0.35, 0.95, 0.35 }, zither("fall", 0.8, 1.1, 0.25) },
		fade = { { Bells, 0.25, 1.1 } },
		ultimate = { { Air.rush, 0.8, 0.8 }, { Flute, 0.7, 0.85, 0.2 }, { Tiger.long, 1, 0.65, 1 }, { Chime, 0.5, 0.9, 0.6 }, bamboo(0.7, 0.95), zither("rise", 0.9, 1) },
		won = { { Tiger.long, 0.5, 0.9 }, { Chime, 0.5, 1.1 }, bamboo(0.6, 1.1, 0.15), zither("flourish", 0.8, 1.15, 0.1) },
		presence = { { Tiger.long, 0.22, 1.35 }, { Bells, 0.14, 1.3 } },
	},
	hit = { { Punch, 0.7, 1 } }, -- someone is struck, any season
	refuse = { { Ping, 0.5, 0.45 } }, -- not enough power
	charged = { { Ping, 0.35, 1.5 } }, -- only the player hears it: the next charge level is ready
}