# Decisions log

Choices made without asking, per the brief ("unclear -> simplest option, log it here").

## Engine and architecture
- **Godot 4.8-stable** (standard GDScript build) was the latest stable at build time. It lives in `tools/godot/` and is git-ignored (re-download instructions are printed by `run_game.bat` if missing).
- **Everything is built in code.** `scenes/main.tscn` is a single node; planets, units, buildings, the gate and the whole UI are constructed by scripts. This kept an unattended build free of hand-edited scene files that could silently break.
- **All five planets live in one scene**, 5000 m apart on X, each a `PlanetZone`. Only the active one is visible; all are simulated every tick. Entities use zone-local coordinates.
- **Simulation is driven by `World.sim_tick(dt)`**, not by per-node `_process`. Tests call it directly, so 40 game minutes run in about six seconds headless.
- **Grid pathfinding (`AStarGrid2D`, 2 m cells) with string-pulling** instead of NavigationRegion3D/NavigationAgent3D. Simpler, deterministic, works headless, and trivially handles buildings and mined-out Earth walls. Local separation steering stops blobbing.
- **Fog of war** is a full-screen depth-reconstruction overlay sampling a per-zone 4 m visibility texture. The minimap reuses the same texture.

## Art and audio
- **Procedural low-poly characters with procedural animation**, not a rigged CC0 pack. No pack matched both factions, and every figure here is an original generic design (helmeted soldier, armoured staff-bearer and so on). No likenesses of actors or named characters are used anywhere.
- **The gate, DHD, iris, pyramid, palace and all buildings are procedural meshes.** Gate symbols are original constellation-style doodles generated from a seed, not copies of the show's glyph artwork.
- **All audio is synthesised at start-up** in `audio_manager.gd` (chevron clunks, vortex, hum, weapons, klaxon, ambience). No show audio, no downloaded sound files.
- **Text is original.** Chevron callouts are generic status lines; the briefing and tips are written for this game, not quoted from episodes.
- Gate scaled up (outer radius 4.3 m) and units scaled 1.35x so both read at RTS camera distance.
- PBR ground textures are CC0 (ambientCG), fonts are OFL, icons are CC BY 3.0 (game-icons.net). See `CREDITS.md`.

## Lore and setting (Seasons 1-2 only)
- Planet 4 is the **original Tollan homeworld** (volcanic). A Goa'uld mining outpost there is a non-canon premise for gameplay.
- Planet 5 is **Heliopolis** (storm coast, ruins give the one-time bonus).
- Earth, Abydos and Chulak use the commonly cited six-symbol addresses by glyph number; Tollan and Heliopolis addresses are **invented**. `data/lore.json` holds them.
- Death Gliders, staff cannons and the iris are in-era. Zat guns, P90s and cargo ships are out of era and absent.
- Named characters do not appear as units (heroes were out of scope anyway).

## Gameplay rules
- **Wormholes** stay open at least 7 s, close about 6 s after the last traveller if nobody else is queued, and hard-cap at 60 s.
- **Iris** has an Auto / Open toggle on SGC Command (default Auto). Auto closes on any non-player incoming wormhole.
- **Manual dialling**: the glyph pad (38 symbols, point of origin added automatically) works. Entering a valid but undiscovered address reveals that world (a deliberate reward for players who know the addresses); anything else gives "Chevron seven will not lock."
- **WASD pans the camera only when the key is not a command-card hotkey** for the current selection. Arrow keys, screen edge and middle-mouse always pan.
- **Abydos alliance**: FOB plus either repelling the first raid or gifting 300 Supplies.
- **Loss by attrition**: Goa'uld holding all four off-world planets for 180 s.
- The Goa'uld AI is allowed to dial any gate (they built the network). Player discovery rules are unchanged.
- On Hard the AI has full map knowledge; Easy and Normal only know what their units and buildings can see.
- **AI garrisons are raised by Jaffa labour**: when an AI squad claims a world it places the garrison and the squad builds it slowly (no slave convoy through the gate). Simplest robust path.
- **AI army ramp**: military size is capped by a time ramp (Normal: 13 + 1.8 per minute, up to the difficulty cap) so the first minutes are not a flood.
- Engineer build/gather hotkeys and building hotkeys are in `data/*.json`.

## Time-boxed / simplified
- No save/load, multiplayer, heroes or space layer (out of scope in the brief).
- Heat haze, blowing sand and rain particles were not added; atmosphere is carried by fog, lighting and sky per biome.
- Nagada is represented by a walled village prop and a drop-off building that appears on alliance, plus six militia; there are no wandering civilian NPCs.
- Export templates were not downloaded, so there is no exported `.exe`; the game runs from the bundled editor binary via `run_game.bat`.
