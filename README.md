# Four seasons powers (Roblox game)

The scripts that run in `Game.rbxl`, as text files so that code tools can read them. The game file is where they run; these are copies.

- `scripts/ReplicatedStorage/Powers`: shared modules. `Config` holds the settings, `Moves` starts the attacks, and `Spring`, `Summer`, `Fall` and `Winter` hold each season's attacks.
- `scripts/StarterPlayer/StarterPlayerScripts/PowersClient.lua`: the player's controls and what they see.
- `scripts/ServerScriptService/PowersServer.lua`: the server's side of the powers.
- `scripts/ServerScriptService/PracticeDummies.lua`: practice targets.
- `scripts/StarterGui/PowersHud`: the on-screen status and controls.

## Design references

A summary of the reference pictures and videos. The files and the full descriptions are in the Obsidian vault, note `Roblox/References explained.md`, not here.

Every power: a dark fighter, light shafts, splash-like licks at the feet, and a see-through animal much bigger than the player, drawn in flowing bright lines. The map stays plain.

- Spring, Azure Dragon: jade green, teal, soft gold. Coiling dragon, dragon breath beam, crystals and light pillar, arc sweep. Script: `Spring.lua`.
- Summer, Vermilion Bird: vermilion, orange, warm gold. Flame feathers, phoenix along a beam, open wings, feather darts. Script: `Summer.lua`.
- Autumn, White Tiger: ivory, amber, bronze. Prowling, leaping and roaring tiger, crescent slash with rocks. Script: `Fall.lua`.
- Winter, Black Tortoise and Snake: navy, icy cyan, silver. Coiling snake, water lance, hexagon shell dome, ice crystals. Script: `Winter.lua`.
- Ultimates, death and victory scenes: picture sheets 3 and 4. Script: `Legend.lua`, `Defeat.lua`.
- Supports ("Bulk Up"): sheets 3 and 4. Script: `Support.lua`.
- Line-drawn spirit animals: video Download (19). Beams: videos (9) and (14). Hits: videos (15) to (18). Creatures: videos (10), (13) and (20) to (24).
