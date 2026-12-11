# Phase 2 report: "Level Up"

All eleven milestones (M0–M10) are done and each one is tagged `phase2-m0` … `phase2-m10`. The game is playable from the main menu to the end screen, with four ages, artifacts, ships and save/load.

![SGC at Age IV](qa/showcase/03_sgc_age4.jpg)

## How to launch

| Way | How |
|---|---|
| Standalone Windows build | `builds/StargatePointOfOrigin.exe` (174 MB, single file, no install). Built locally; `builds/` is not in git. |
| From source | Put the Godot 4.8 stable binary in `tools/godot/` and double-click `run_game.bat`. Or open `project.godot` in the Godot editor and press F5. |
| Rebuild the exe | Create an empty `tools/godot/_sc_` file, then run `Godot_v4.8-stable_win64_console.exe --headless --path . --export-release "Windows Desktop" builds/StargatePointOfOrigin.exe` and delete `_sc_` afterwards. The export templates go in `tools/godot/editor_data/export_templates/4.8.stable/`. |

## New controls

| Key | Action |
|---|---|
| F6 / F7 / F8 | Archive (artifacts) / Tech tree (both factions, by age) / Economy overview |
| P or Pause | pause and resume (the camera and UI keep working) |
| + / − | game speed x0.5, x1, x1.5, x2 |
| Esc → Save Game / Load Game | 3 save slots, plus an autosave every 5 minutes. The main menu has CONTINUE and LOAD GAME. |
| AGE button (top bar) | requirements for the next age; advance at SGC Command or the Palace |
| T | SGC ↔ Area 51 transport (Age III) |
| J / B / R / U / L | ship commands: jump, Prometheus (moved from P), rings, bombard, launch fighters |
| V | send a MALP (moved from P) |
| Ctrl+F | camera follows the selection |
| Period | cycle through idle Engineers |

## What's new

### Movement and look

| | |
|---|---|
| ![](qa/showcase/09_battle_abydos.jpg) | **Characters and movement (M1).** Rigged and animated CC0 characters (KayKit), with looks per faction and tier. Units accelerate and turn, move in formation and recover when stuck. The camera has eased panning, pitch that depends on zoom, and a 45° snap. |
| ![](qa/showcase/10_unit_lines_veterancy.jpg) | **Unit lines and veterancy (M5).** Every unit has Tier II and III versions, plus levelled Armory and Training Grounds techs. Veterans earn chevrons and get a promotion effect. |

### Earth and the economy

| | |
|---|---|
| ![](qa/showcase/04_earth_sectors.jpg) | **Earth economy (M2).** The SGC is 200 m wide. Sectors B, C and D open behind animated blast doors. Production buildings have 3 levels, Engineers staff them (+15% each), and holding a planet gives a bonus. |
| ![](qa/showcase/05_artifact_carried.jpg) | **Artifacts (M3).** 8 types at 11 guarded sites, plus combat salvage and glider wrecks. Units carry artifacts back to the Research Lab to unlock 7 tech projects. Goa'uld guards hunt down carriers. |
| ![](qa/showcase/06_archive.jpg) | Archive screen (F6). |

### Ages and maps

| | |
|---|---|
| ![](qa/showcase/02_sgc_age1.jpg) | **Four ages per faction (M4).** Each age has a requirement checklist and its own building dressing, announced with a banner and fanfare. The Goa'uld AI moves through the ages on its own schedule. |
| ![](qa/showcase/17_palace_age4.jpg) | Palace of Apophis at Age IV. |
| ![](qa/showcase/16_heliopolis_storm.jpg) | **Bigger planets (M6).** Abydos and Chulak are 500 m wide; P3R-636 and Heliopolis are 400 m. Terrain is built in culled chunks, the edges have hills and sea, and every planet gets a landmark and an alternative route. |

### Area 51 and ships

| | |
|---|---|
| ![](qa/showcase/11_area51.jpg) | **Area 51 and ships (M7).** Area 51 opens in Age III; it has no Stargate and is reached by a 30 s transport from the SGC. It adds the X-302, the Prometheus, the Orbital Defense Battery and the Planetary Cannon. |
| ![](qa/showcase/12_hatak_over_chulak.jpg) | Ha'tak in orbit over Chulak. Ships move in orbit or through hyperspace, bombard the ground, use rings, launch fighters and fight each other automatically. |
| ![](qa/showcase/13_bombardment.jpg) | Orbital bombardment, with a 3 s warning marker on the ground. |
| ![](qa/showcase/14_rings.jpg) | Transport rings. |
| ![](qa/showcase/15_hyperspace_window.jpg) | Hyperspace window. |

### Polish (M8)

| | |
|---|---|
| ![](qa/showcase/07_kawoosh.jpg) | **Visual polish (M8).** Two-shell kawoosh with spray and flash, weather on every planet, burning buildings and a sinking collapse. Recorded CC0 sounds (OpenGameArt) sit on top of the synth set. |
| ![](qa/showcase/08_event_horizon.jpg) | Event horizon. |

### Screens (M9)

| | |
|---|---|
| ![](qa/showcase/18_tech_tree.jpg) | **Screens and saving (M9).** Tech tree (F7) for both factions, by age. Cards show done, ready, busy or locked. |
| ![](qa/showcase/19_economy_overview.jpg) | Economy overview (F8): income by source over the last 60 s, production and staffing, bonuses, and Engineer jobs. The Objectives box (top right) suggests next steps. Save/load is covered by a round-trip test at minutes 20 and 45. |
| ![](qa/showcase/20_galaxy_map.jpg) | Galaxy map. |

## Measured

| Check | Result |
|---|---|
| Automated tests | 347 checks. 3 full runs in parallel: 347/347, 347/347, 346/347. The single failure was the save test colliding between the parallel runs; fixed with a per-process save slot. |
| Real-input smoke test (`-- --shot=input`) | 25/25 with simulated mouse and keyboard: select, move, build menu and placement, box select, gate dial, galaxy map, pause menu, F6/F7/F8 and Esc, Age panel, P pause and resume, + and − speed, saving to a slot. |
| Stress test: 200 v 200, plus a Prometheus and a Ha'tak, with weather, on 500 m Abydos (2560×1369, High preset, RTX 5070 Ti) | 3 runs, about 62–63 FPS average. 1% low 48–55 FPS, minimum 42–48 FPS. Simulation tick is 7 ms; the GPU takes 3.6 ms. |
| Windows export | Succeeds. The exe boots headless and runs a windowed game with no errors. |
| `check.sh` (import plus boot) | clean |

## AI soak (Normal Goa'uld vs a passive player)

8 runs in parallel after the final tuning, plus the 3 full-suite runs. All of them pass every check.

| Measure | Result | Brief target |
|---|---|---|
| Age II | 12–13 min | 10–12 |
| Age III | 27–29 min | 22–28 |
| Age IV | 43–47 min | — |
| Passive player loses at | 34–44 min | 35–45 |
| Al'kesh | up to 3 alive, in every run | — |
| Ha'tak | appears in every run | — |
| AI idle with resources to spend | never more than 60 s | — |
| Memory | flat (208 → 209 MB) | — |

Every balance change, with before and after numbers, is in `docs/DECISIONS.md` under "M10 balance". The main ones:
- the Kinsey countdown goes from 3 to 5 minutes;
- the AI expands more slowly;
- Ha'tak and Al'kesh costs shift toward naquadah;
- the AI can trade a surplus resource for one it is short of ("tribute");
- the AI always keeps a first pair of Al'kesh;
- the AI recovers building sites that have stalled.

## Known issues

- **Al'kesh are strong against outposts.** Two Al'kesh raze an undefended five-building outpost in about a minute.
- **Al'kesh don't raid a passive player.** They raid off-world Tau'ri buildings, and a passive player has none. Earth is defended by the Ha'tak campaign instead.
- **AI tribute.** The Goa'uld AI trades its surplus resource for a scarce one at a fixed rate; the player can't do this. It is a balancing aid and is listed as "Tribute" in the AI's income.
- **AI ages.** The AI reaches Age II and Age III at the slow end of the brief's targets (12–13 and 27–29 min), and the tests allow up to 13.5 and 30 min.
- **Save/load simplifications.** Visual effects in progress (explosions, kawoosh, bombardment markers) are not saved. Units that were mid-way through a gate reappear at that gate. A save from an older build is refused (version check).
- **French localisation skipped.** It is logged in DECISIONS; all text is English.
- **Movement test flake.** The cluttered-course movement test reported 1 stuck unit once in about 10 runs.
- **Stress minimum.** One stress run dipped to a 42 FPS minimum in its worst frame; two re-runs gave 47–48.
- **Audio.** Recorded sounds cover hits, building, doors, the iris, weapons and ships. Explosions and collapses still use the synth set. No human has listened to the full mix.

## Top 5 next steps

1. **SG-1 hero units.** Four unique, generically named field-team heroes with abilities and respawn, which would raise the stakes of off-world missions.
2. **Diplomacy.** Tok'ra, Asgard and Tollan as minor factions with missions that grant techs or units, building on the existing Abydos alliance.
3. **More planets.** For example Cimmeria, Argos and the Land of Light, with the gate address book growing through discovery.
4. **A campaign.** A short scripted mission chain from season 1 to 2, with briefings, using the existing objectives box.
5. **Localisation and accessibility.** French first, then rebindable keys, colour-blind-safe faction colours and UI scaling presets.
