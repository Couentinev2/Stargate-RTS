# Progress log

Read `docs/BRIEF.md` first after any context reset, then this file.

## Status: all milestones M0-M9 worked through. Game launches at the main menu and is playable start to finish.

| Milestone | State | Notes |
|---|---|---|
| M0 setup | done | Godot 4.8 in `tools/godot/`, project, launchers, git |
| M1 lore + design | done | `docs/LORE.md`, `docs/DESIGN.md`, `data/lore.json` |
| M2 core RTS | done | terrain, camera, selection, orders, gather, build |
| M3 combat, units, buildings | done | 8 units + MALP + militia, all buildings, armor mods, turrets |
| M4 planets, gates, discovery | done | 5 planets, full gate sequence, iris, MALP, cartouche, ruins, research |
| M5 AI | done | `scripts/ai/` director + squads, F9 overlay |
| M6 flow + UI | done | menu, loading tip, briefing, HUD, minimap, dial dialog, galaxy map, pause, settings, end screen |
| M7 visual polish | done (3 review passes) | see notes below |
| M8 audio, alliance, upgrades | done | audio is synthesised; never listened to by a human |
| M9 QA + report | done | `MORNING_REPORT.md` |

## How to verify
- `./check.sh` : import + headless boot, prints any script errors (none).
- `tools/godot/Godot_v4.8-stable_win64_console.exe --headless --path . res://tests/run_tests.tscn` : 113 checks, exit 0. Log in `qa/logs/tests.txt`. Add `-- --quick` to skip the 40-minute soak, `-- --only=<name>` for one group.
- `... --path . -- --screenshot-tour` : 23 screenshots into `qa/screenshots/`.
- `... --path . -- --shot=input` : simulated mouse/keyboard smoke test (12 checks, prints `INPUT ok/FAIL`).
- `... --path . res://tests/stress_battle.tscn` : 200 v 200, writes `qa/logs/stress.txt`.

## Measured
- Tests: 113 passed, 0 failed (about 18 s).
- Soak: Normal AI vs a passive player, 23 game minutes to defeat, simulated in about 6 s, memory flat at 169 MB, AI never idle with resources to spend.
- Stress 200 v 200: avg 84.6 FPS, 1% low 73.3, min 54.7 at 2560x1369, High preset (RTX 5070 Ti).
- Input smoke test: 12 of 12.

## Screenshot review notes (honest)
**Pass 1** (first full tour)
- Main menu, battle, gate vortex: good.
- Earth: washed in blue volumetric haze, flat. Chulak: hazy, low contrast. Tollan: everything one orange hue. Heliopolis: too dark.
- Fix: per-biome fog cut by half or more, bunker fog off, suns brighter, Tollan ground re-tinted to grey ash, Heliopolis ambient raised.

**Pass 2** (dev shots after the retune)
- Earth now crisp with readable concrete, hazard stripes and rock walls. Tollan went too dark brown.
- Fix: Tollan ambient 1.5, sun 2.8, cooler ground tints. Result: grey ash with amber Goa'uld structures and teal crystals, the best-separated palette of the five.

**Pass 3** (second full tour)
- Found a real bug from the pictures: galaxy map, dial dialog, pause and end screens were zero-sized (anchors set after entering the tree), so the galaxy map drew only its title over the game. Fixed with `set_anchors_and_offsets_preset`; all four now render correctly.
- Remaining nits, not fixed: a large wall shadow across the top-left of the Earth room; the void beyond map edges is visible at steep camera yaw; the vortex is a bright white cone rather than a textured splash; characters are blocky by design.

## Known gaps
See "Known issues" in `MORNING_REPORT.md`.


# Phase 2 progress

- **M0** (tag `phase2-m0`): Phase 2 brief saved, JPEG screenshots, curated `qa/showcase/`, lore research for seasons 1–6 (`docs/LORE.md` section 6). "Tollan" is now P3R-636.
- **M1** (tag `phase2-m1`): rigged and animated CC0 characters (KayKit) with faction and tier looks; acceleration and turning, formations, stuck recovery; camera with eased pan, zoom-dependent pitch, 45° snap, Ctrl+F follow. Movement test (48 units through clutter: 0 stuck). Stress 200 v 200: 59 FPS avg (was 28 before mesh merging and animation level of detail).
- **M2** (tag `phase2-m2`): Earth is 200 m with Sectors B/C/D behind animated blast doors; Requisitions Office, Fabrication Shop (3 levels each), Infirmary, Naquadah Generator Room; Engineer staffing (+15% each, up to 3); planet control bonuses (Abydos Naquadah, P3R-636 Materials, Heliopolis research speed) with tooltips. New tests: `earth_economy`, `planet_bonus`. Dev shot: `-- --shot=economy`.
- M3 artifacts: 8 types, 11 guarded sites, combat salvage, glider wrecks (Engineers salvage 20 s), carry-to-Earth delivery to the Research Lab, duplicates -> resources, 7 artifact-gated tech projects (Plasma Turret, Zat Sidearms stun, Field Medicine regen, Naquadah Generator, Alien Languages, X-302 / Prometheus stubs for M7), Archive screen (F6), minimap diamonds, Goa'uld guards hunt carriers and recover dropped artifacts. Tests 180/180.
- M4 four ages: ages.json for both factions, requirement checklist (top-bar AGE panel + SGC Command tooltip), advance at SGC Command / Palace, Missile Team and Death Glider moved to Age II, per-age building dressing for both factions, banner + fanfare + camera shake, Goa'uld AI ages on a per-difficulty schedule (Normal Age II at 11.5 min measured). Age IV waits for the Area 51 Research Complex (M7). Tests 208/208.
- M5 unit lines, techs, veterancy: Tier II/III lines for every current unit (new names, stats, looks), leveled Armory/Training Grounds techs, Training Doctrine, Symbiote Vigor, veterancy with chevrons and promotion effect, AI develops lines and techs. Tests 232/232.
- M6 bigger planets: Abydos and Chulak 500 m, P3R-636 (Tollan) and Heliopolis 400 m, SGC stays 200 m. Layouts spread over the bigger maps; terrain built in 64 m chunks (culled per chunk); rising backdrop hills and deepening sea past every edge, hazed instead of black; a beacon spire landmark, an extra Naquadah field and an alternative route on each off-world planet; prop density scales with area. Stress 200 v 200 on the 500 m Abydos: 70 FPS avg, 1% low 60. Long paths across a 500 m map under 1 ms. New test `maps`. Dev shot: `-- --shot=edges`. Tests 257/257.
- M7 Area 51 and ships: Area 51 (Nevada, no gate, Age III, 30 s transport from the SGC) with runway, hangars, tower and ring pad; Research Complex, Hangar, Shipyard, Orbital Defense Battery, Planetary Cannon. X-302 fighter (no gate, docks in the Prometheus), Al'kesh bomber (90 s hyperdrive, Heavy Al'kesh line, drops a Hyperdrive Core). Orbital layer: Prometheus and Ha'tak in orbit or hyperspace (30-60 s), bombardment with a 3 s ground marker, rings up/down (20 pop), fighter launch and docking, automatic ship battles, anti-orbit guns, repair over friendly worlds. HUD fleet buttons, ship panel and command card (J/B/R/U/L). Goa'uld AI raids with Al'kesh and runs a Ha'tak campaign. New tests `area51`, `ships`, `ai_fleet`. Dev shots: `-- --shot=area51`, `-- --shot=ships`.
- M8 visual and audio polish: swirling two-shell kawoosh with spray and flash; weather on every location (sand, mist and pollen, embers and ash, rain and lightning, heat dust, dust motes) scaled by graphics preset; Heliopolis wet slate instead of white patches; redder lava; burning buildings below 25% HP and sinking collapse; hyperspace window ring; ships in view in the sky; CC0 recorded sounds (OpenGameArt) on top of the synth set plus new rings, hyperspace and thunder sounds. Stress 200 v 200 + 2 capital ships + weather on 500 m Abydos: 64.7 FPS avg, min 51. Dev shots: `-- --shot=weather`, `-- --shot=ships`. Tests 315/315.
- M9 UX: game speed (P pause, +/- x0.5-x2, sim-only), save/load (3 slots + 5-min autosave, pause menu and main menu CONTINUE/LOAD, round-trip test at min 20 and 45), Tech Tree (F7, both factions by age), Economy overview (F8, income by source over 60 s, production/staffing, bonuses, Engineer jobs), Objectives box. Hotkeys MALP V, Prometheus B, Plasma Analysis L. French skipped (logged). New UI only verified headless; screenshots pending. Tests 343/343.
- M10 balance, QA, export: AI and economy tuned from parallel soak runs (Normal AI vs passive player: loss at 34-44 min, Ages II/III/IV at about 12/28/44 min, Al'kesh and Ha'tak every run), stalled-site recovery, real-input smoke test extended to 25 checks (F6-F8, pause, speed, save), Windows export to `builds/StargatePointOfOrigin.exe`, new `qa/showcase/` set, `PHASE2_REPORT.md`. Tests 347/347. Stress 200 v 200 + ships + weather: about 62 FPS avg.
- After M10 (user requests): mouse group bar (ARMY / groups / + GROUP, Ctrl+A), freed-target script errors fixed, scripted gameplay video (`-- --shot=video` with `--write-movie`). Input smoke test 29/29, tests 347/347.
- M11 economy rework (user design): unlimited Supplies/Materials (∞), scarce naquadah from mines, the Abydos alliance or Goa'uld mines; Requisitions/Fabrication become training/construction speed; AI mines and targets Tau'ri mines. New test `mines`. Tests 361/361.
