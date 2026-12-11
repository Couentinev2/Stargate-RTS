# Morning report: Stargate - Point of Origin

The prototype launches at a main menu and plays through to victory or defeat across five planets. All 113 automated checks pass. No human has played or listened to it yet, so balance and audio are untested by ear and hand.

## Launch
Double-click **`run_game.bat`** (Windows). It starts the bundled Godot 4.8 binary in `tools/godot/`. `run_game.sh` / `run_game.command` do the same on Linux / macOS if you drop the matching Godot binary in that folder.

## Controls
| | |
|---|---|
| Pan | WASD, arrow keys, screen edge, hold middle mouse |
| Zoom / rotate | mouse wheel / Q and E |
| Select | left-click, drag a box, Shift adds, double-click selects all of a type on screen |
| Orders | right-click: move, attack, gather, build/repair, enter an open gate |
| A / S / H | attack-move / stop / hold position |
| Z / X / C | stance: aggressive / defensive / hold fire |
| B | build menu (Engineers); R rotates, Shift places several |
| G | send selection through the Stargate (pick a destination) |
| Ctrl+1-9, 1-9 | set / recall control groups |
| . (period) | next idle Engineer |
| F1-F5 | jump to Earth / Abydos / Chulak / Tollan / Heliopolis |
| Tab or M | galaxy map |
| Space | jump to the last alert |
| Esc | cancel, deselect, then pause menu |
| F9 | AI debug overlay |

Command-card hotkeys are shown on each button. WASD only pans when the key is not a hotkey for the current selection.

## What is implemented
- **Five planets**, all simulated at once: Earth (underground base, mineable walls), Abydos (desert, pyramid, Nagada, cartouche), Chulak (forest, palace, AI home), Tollan (volcanic, Goa'uld outpost), Heliopolis (storm coast, ruins bonus).
- **Economy**: Supplies, Materials, Naquadah; workers haul to drop-offs; infinite Field Kitchen / Slave Fields nodes; funding per held planet; 200 population cap.
- **Units**: Engineer, Rifleman, Heavy Weapons, Missile Team, Slave, Jaffa, Serpent Guard, Death Glider, plus MALP and Abydonian militia. Armor multipliers, splash, air targeting rules, stances, hold, attack-move, focus fire.
- **Buildings**: all nine Tau'ri and eight Goa'uld structures, construction by workers, queues, rally points, turrets, three upgrades per faction.
- **Stargate**: ring spin, seven chevron locks with callouts, lethal vortex with a ground marker, shimmering horizon with ripples, one-way travel, auto-close, request queue, both activation modes, Close Gate, iris (Auto / Open), MALP.
- **Discovery**: only Earth and Abydos known at start. Chulak by tracing an enemy wormhole or research; Tollan by reaching the cartouche; Heliopolis by research. Manual glyph-pad dialling.
- **Abydos alliance**: FOB plus repelling a raid or gifting 300 Supplies gives tribute, militia and a Nagada drop-off.
- **AI**: gathers, builds, rebuilds, researches upgrades, scouts through the gate, counters what it sees, harasses, masses and assaults, claims empty worlds, retreats when outmatched, recalls to defend Chulak. Three difficulties.
- **Flow and UI**: main menu, settings (graphics preset, volumes, UI scale, edge pan, cinematic, worker flee), loading tip, briefing, themed HUD, minimap with fog and pings, alerts, dial dialog, galaxy map, pause, help, end screen with stats.

## Measured
| | |
|---|---|
| Automated tests | 113 passed, 0 failed |
| Input smoke test (simulated mouse and keys) | 12 of 12 |
| Stress, 200 v 200, 2560x1369, High | avg 84.6 FPS, 1% low 73.3, min 54.7 |
| Soak, Normal AI vs passive player | defeat at 23 game minutes, memory flat (169 MB), AI never idle with resources to spend |
| Headless boot | no script errors |

## Screenshots
![Main menu](qa/showcase/v1_01_main_menu.jpg)
![Vortex on Earth](qa/showcase/v1_05_kawoosh.jpg)
![Open wormhole on Abydos](qa/showcase/v1_19_abydos_wormhole_open.jpg)
![Battle on Abydos](qa/showcase/v1_17_battle_abydos.jpg)
![Tollan outpost](qa/showcase/v1_14_tollan_landmark.jpg)
![Galaxy map](qa/showcase/v1_21_galaxy_map.jpg)
![Dial dialog](qa/showcase/v1_20_dial_dialog.jpg)

Curated JPEGs are in `qa/showcase/`; the screenshot tour writes the full set to `qa/screenshots/` (not tracked).

## Known issues
- **Nobody has played it.** Everything is verified by headless tests, a simulated-input test and screenshots. Balance, pacing and feel are first guesses, especially Easy and Hard (only Normal has a full-game test).
- **Audio is unheard.** Every sound is synthesised in code and plays without errors, but I could not listen to it. Expect some of it to need retuning or replacing.
- **Not built** (logged in `docs/DECISIONS.md`): heat haze, blowing sand and rain particles; wandering Nagada civilians; an exported `.exe` (no export templates downloaded).
- **Visual nits**: a wide wall shadow across part of the Earth room; the void past map edges shows when the camera is rotated; the vortex is a plain bright cone; characters are blocky primitives.
- **AI shortcuts**: garrisons on claimed worlds are built by the escorting squad rather than by slaves sent through the gate; the AI may dial any world without discovering it; Hard sees the whole map.
- A passive player loses at about 23 minutes on Normal. Holding one off-world FOB prevents that loss condition, but the timing has not been felt by a person.
- If the game process is killed from outside, Godot prints leak warnings on exit. Quitting from the menu is clean.
- `.git` is about 220 MB because full-size PNG screenshots were committed more than once.

## Top 5 next steps
1. Play a full Normal game and tune economy rates, raid timing and unit costs from what it feels like.
2. Listen to the audio; replace the weakest synthesised sounds with CC0 recordings.
3. Swap primitive characters for a rigged CC0 character pack with real animations.
4. Add weather and atmosphere particles (sand, rain, embers) and a textured vortex.
5. Export a standalone build and shrink the repo (JPEG screenshots, history squash).

## Where things are
`docs/DESIGN.md` (how it fits together), `docs/DECISIONS.md` (choices made without asking), `docs/PROGRESS.md` (verification commands and review notes), `docs/LORE.md`, `CREDITS.md`, `data/*.json` (all balance numbers).
