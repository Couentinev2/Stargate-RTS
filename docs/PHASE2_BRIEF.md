# Phase 2 "Level Up" brief (condensed, complete)

Saved from the owner's Phase 2 message. **Re-read this file and `docs/PROGRESS.md` after any context reset.**
The original v1 brief is `docs/BRIEF.md`. Where they conflict, **this brief wins**; log each such change in `docs/DECISIONS.md`.

Act as an autonomous senior game developer continuing the existing Godot 4 project. Nobody answers questions. Work through every milestone, verify everything, leave a game that launches, plays and is clearly better than v1.

## 0. Rules / before you start
- Read existing docs (`docs/BRIEF.md`, `MORNING_REPORT.md`, `docs/DESIGN|DECISIONS|PROGRESS|LORE.md`, `data/*.json`) first.
- All v1 operating rules still apply: never ask questions, log decisions, commit often, never leave main broken, CC0/OFL assets only listed in `CREDITS.md`, no logins/paid assets, stay inside the project folder.
- Tag `v1-prototype` before any change (done). Work on main. **Never rewrite git history.**
- Baseline: all v1 tests (113), headless boot, input smoke test must pass before starting and keep passing. When Phase 2 intentionally changes a rule, update the test and log why.
- Repo hygiene: screenshots as JPEG q85, gitignore `qa/screenshots/` except ~12 curated images in `qa/showcase/`; run `git gc`.
- Fix known v1 issues while in those areas: blocky characters, plain-cone vortex, wide Earth wall shadow, void past map edges, no weather particles (heat haze, sand, rain), no Nagada civilians, AI dialing worlds it shouldn't know (keep only if lore-justified, document).
- Lore check: is a Goa'uld outpost on "Tollan" canon? If not, re-theme/rename (e.g. a canon Goa'uld mining world), keep the map, log it. Update `docs/LORE.md`. Research Seasons 1–6 (~20–30 searches, verify episode refs): X-301 from two Death Gliders, X-302, Prometheus (X-303/BC-303), Al'kesh, Tel'tak, ring transporters, Ha'tak, hyperspace windows, Area 51's role, naquadah generator, healing device, sarcophagus, zat'nik'tel, staff weapons.

## 1. Goal
Earth is the home economy and grows. What you bring back (naquadah, planet bonuses, **artifacts**) pushes the civ through **4 ages**, upgrades units, and finally unlocks **spaceships** from reverse-engineered alien tech.

## 2. Earth: SGC grows
- Earth map ~200×200 m. Sealed sectors behind blast doors; unlocking plays a blast-door animation (sirens, warning lights, grinding doors) and adds buildable floor + new rock-wall nodes.
  - Sector B: Age I, 150 Mat. Sector C: Age II, 300 Mat + 100 Sup. Sector D: Age III, 500 Mat + 200 Sup + 50 Naq.
- Rock-wall mining stays. Each age changes SGC Command's look.
- Home production buildings (Earth only):
  - Requisitions Office (I, 100 Mat): +30 Sup/min; Lv2 (Age II, 150 Mat) +60; Lv3 (Age III, 300 Mat + 50 Naq) +100.
  - Fabrication Shop (I, 120 Mat): +20 Mat/min; Lv2 (II) +40; Lv3 (III) +70.
  - Infirmary (II, 150 Mat + 50 Sup): heals units within 15 m at 2 HP/s; units arriving via Earth's gate heal over time.
  - Naquadah Generator Room (III, 300 Mat + 150 Naq, needs its artifact research): +25% to every Earth production building; powers the Area 51 Shipyard.
- Staffing: up to 3 Engineers per production building, +15% each; show workers in/beside it.
- Keep v1 funding per held planet and rock walls.
- Balance: fully upgraded Earth ≈ 40% of a strong mid-game economy; rest and all Naquadah from offworld.

## 3. Offworld bonuses and artifacts
- Offworld nodes gather 25% faster than Earth walls and are larger. Naquadah only offworld.
- Planet bonuses while controlled (Abydos: or allied), shown on galaxy map and a top-bar tooltip: Abydos +40 Naq/min (keeps v1 alliance perks); Tollan/renamed +30 Mat/min; Heliopolis research and age-up 25% faster; every planet +funding.
- **Artifacts**: unique glowing pickup with soft far-visible light beam and minimap icon.
  - Sources: fixed sites 2–4 per offworld planet (ruins, caches, crash sites, cartouche), mostly guarded; battlefield salvage drops; Death Glider shot down → smoking wreck 180 s, Engineers salvage 20 s → "Death Glider Wreckage"; Al'kesh wrecks → Hyperdrive Core.
  - Carry: any Tau'ri infantry right-clicks to pick up; 1 each; carrier 30% slower, can't attack; dies → drops it there. Must go **through the gate to Earth** and deliver to Research Lab (or Area 51 Research Complex).
  - Delivery: "Artifact secured!" alert, fanfare, Archive entry, linked research unlocks. First of a type unlocks; duplicates convert to Naq or Mat with a message.
  - Goa'uld: AI guards sites, treats carriers as high priority; Goa'uld units pick up dropped artifacts and return them to their site.
  - Archive screen: every type; unknown ones as silhouettes with a hint.
  - Never block: every age-required artifact has ≥1 guaranteed fixed source.
  - Table: Cartouche Rubbing (Abydos cartouche; v1 trigger also spawns item; counts toward Age II; keeps "Translate the Cartouche"); Staff Weapon (Jaffa salvage 10%, caches; req Age III; research "Plasma Weapon Analysis" → Tau'ri plasma turret); Zat'nik'tel (Serpent Guard salvage 20%, caches; req Age III; "Zat Sidearms": Rifleman/Engineer shots briefly stun); Goa'uld Healing Device (Chulak temple ruins, outpost world; "Field Medicine": infantry regen out of combat); Naquadah Sample (Abydos mines; "Naquadah Generator" research needed for Generator Room); Heliopolis Repository Tablet (Heliopolis ruins; research and ages 20% cheaper and faster, "Alien Languages"); Death Glider Wreckage (shot-down gliders + 1 guaranteed crash site; req Age IV; "X-302 Program"); Goa'uld Hyperdrive Core (guarded Tel'tak crash site guaranteed, shot-down Al'kesh; req Age IV; "Prometheus Project").

## 4. Four ages (advance at SGC Command)
- Tau'ri:
  - I Stargate Program (~S1): start; v1 content minus Missile Team.
  - II Offworld Operations (~S2–3): 500 Sup, 400 Mat; 1 artifact delivered; a FOB on any offworld planet; 60 s. Unlocks Missile Team, Infirmary, Sector C, Tier II unit upgrades, Lv2 production, Armory techs II.
  - III Reverse Engineering (~S4–5): 1200 Sup, 1000 Mat, 250 Naq; Staff Weapon + Zat'nik'tel + 1 other artifact delivered; control or ally 2 offworld planets; 90 s. Unlocks Area 51, Naquadah Generator Room, Sector D, Tier III, Lv3 production, Armory III.
  - IV Space Command (~S5–6): 2500 Sup, 2000 Mat, 800 Naq; Death Glider Wreckage + Hyperdrive Core delivered; Area 51 Research Complex built; 120 s. Unlocks Hangar (X-302), Shipyard (Prometheus), Orbital Defense Battery, Age IV techs.
- Goa'uld (AI): I Apophis's Domain (Slave, Jaffa, Serpent Guard); II Expanding Dominion (resources + control 2 planets; Death Glider, Tier II); III Al'kesh Squadrons (resources + Naq + control 3 planets, or 15 min in Age II; Al'kesh, Tier III); IV Ha'tak Armada (big resources + Naq; Ha'tak). Names refine with lore.
- Pacing on Normal (AI and efficient player): II at 10–12 min, III at 22–28, IV at 40–50.
- v1 changes: Missile Team → Tau'ri Age II; Death Glider → Goa'uld Age II; re-tune first raid timings.
- Age-up feel: fanfare, full-width banner with age name + paraphrased lore quote, camera shake on Earth. Buildings have 4 visual tiers per age (props, lights, antennas, reinforced walls, banners, materials; Goa'uld more gold and obelisks). UI accents evolve slightly per age.

## 5. Unit level-ups
- Line upgrades at the training building, tier needs matching age; affect existing and future units; change name, stats and look.
  - Engineer: SGC Engineer → Field Engineer (II, +20% gather/build) → Combat Engineer (III, another +20%, better sidearm, repair 2×).
  - Rifleman → Veteran Rifleman (II, +20% HP, +15% dmg) → Special Forces (III, +20% HP, +20% dmg, +2 range).
  - Heavy Weapons → Heavy Assault (II, +25% splash radius, +15% dmg) → Naquadah Demolitions (III, +30% vs buildings and heavy).
  - Missile Team: unlocked II → Advanced Missile Team (III, +4 range, +20% vs air and capital ships).
  - Slave Laborer → Overseen Laborer (II, +20% gather). Jaffa Warrior → Jaffa Veteran → First Prime's Guard (name via lore). Serpent Guard → Elite Serpent Guard → Apophis's Honor Guard. Death Glider (unlock II) → Improved Glider (III). Al'kesh (III) → Heavy Al'kesh (IV).
  - Costs: Tier II ~200 Sup + 150 Mat, 45 s; Tier III ~400 Sup + 300 Mat + 75 Naq, 75 s.
- General techs: Tau'ri Armory: Body Armor I–III, Ammunition I–III, Training Doctrine (faster training). Goa'uld Forge: Armor Plating I–III, Staff Focusing I–III, Symbiote Vigor (regen). Each level needs the matching age.
- Veterancy: XP from damage dealt and kills, scaled by unit pop cost. 3 ranks shown as 1–3 small gold chevrons above the health bar; each +10% HP and +10% dmg; rank 3 also +10% attack speed. Small sound + effect on promotion.

## 6. Area 51, ships, orbital layer
- Area 51 (Age III): 6th zone, Earth surface, Nevada desert, runways, hangars, mountains, heat shimmer, ~350×350 m. Galaxy map shows Earth with two sub-locations; F1 twice toggles SGC/Area 51. Units move between them by Transport (SGC elevator / airstrip), 30 s, progress indicator, no gate.
  - Buildings: Research Complex (artifact delivery, +20% research speed, required for Age IV); Hangar (IV, X-302s); Shipyard (IV, Prometheus, needs Generator Room); Orbital Defense Battery (IV, also at FOBs). Built by Engineers.
- Ships:
  - X-302 Fighter: Tau'ri IV, 0/200/120, pop 3, 220 HP; fast air superiority, counters Gliders/Al'kesh, weak vs capital ships; can't use gate; travels between planets only aboard Prometheus (carries 6).
  - BC-303 Prometheus: Tau'ri IV, 1500/2500/1200, pop 20, 6000 HP; capital ship in orbit; limit 1.
  - Al'kesh: Goa'uld III, 0/250/150, pop 5, 400 HP; bomber, heavy vs buildings and ground clusters, weak vs fighters and Missile Teams; own slow hyperdrive (90 s between planets).
  - Ha'tak: Goa'uld IV, 1500/2500/1200, pop 20, 8000 HP; capital in orbit; limit 1 Easy/Normal, 2 Hard.
- Orbital layer: every planet has an orbit (logic in GameState). Capital ship is in orbit or in hyperspace. Hyperspace: select ship on galaxy map, pick a **discovered** planet; window opens (Goa'uld orange-red, Tau'ri blue-white); 30–60 s shown on galaxy map; exits above destination.
  - Visuals: when viewing that planet, ship hovers high above: huge slowly drifting silhouette, lights, engine glow, soft shadow over the map. Ha'tak over Chulak must look epic.
  - Orbital actions: **Bombard** (~12 m target circle, 3 s warning marker, heavy area damage, 60 s cooldown; Ha'tak golden bolts, Prometheus missile + railgun tracers). **Ring Transport** (up to 20 pop infantry down to a spot, or up from 10 m radius; 5 rings dropping with light column). **Launch Fighters** (Prometheus launches its X-302s; Ha'tak up to 4 free Gliders, rebuilt slowly).
  - Capital ships in the same orbit fight automatically with visible beams/missiles/explosions high in the sky and icons on the galaxy map; Prometheus ≈ Ha'tak, fighters decide.
  - Ground units can't hit orbit. Orbital Defense Battery (Tau'ri) and a Goa'uld equivalent (name via lore) can. X-302s and Gliders do small damage to capital ships.
  - Earth not fully safe: enemy Ha'tak can reach Earth orbit; bombard and ring troops into **Area 51 only**; SGC too deep. Alert "Goa'uld mothership in Earth orbit!".

## 7. AI updates (keep v1, add)
- Ages at the pacing targets per difficulty, balancing economy/defence/aging. Researches line upgrades and techs, keeps countering.
- Artifacts: guards sites, **hunts carriers** as top priority, picks up dropped artifacts.
- Al'kesh raids undefended planets and production buildings via hyperspace, then retreats.
- Ha'tak: bombards player strongholds and rings in Jaffa assault groups; attacks Area 51 in Earth orbit; fights Prometheus with Glider support; leaves through hyperspace at 25% HP to repair at Chulak.
- Normal must stay beatable; scripted passive player should lose at ~35–45 min.
- F9 overlay: age progress, artifact targets, ship plans.

## 8. Bigger planets
- Sizes: Abydos 500, Chulak 500, Tollan/renamed 400, Heliopolis 400, SGC ~200 with sectors, Area 51 350.
- Chunked terrain (e.g. 64 m chunks) with LOD and culling; async chunk-aware nav baking; fog grid may use 4 m cells; update minimap and camera bounds.
- Each planet: 3–5 POIs (artifact sites, ruins, caches, crash sites, Tel'tak wreck), several resource fields, choke points and alternative routes, landmarks visible from far, Nagada civilians and ambient wildlife if lore fits.
- Map edges: terrain skirts, distant mountain/backdrop meshes, sky fills every camera angle.

## 9. Graphics overhaul (hard requirement; ≥4 screenshot review passes)
1. **Real animated characters (MANDATORY)**: replace every blocky primitive with rigged, animated CC0 models. Try Quaternius (quaternius.com, poly.pizza, OpenGameArt), KayKit (itch.io, GitHub), Kenney. Shared rig/anim set: idle, walk, run, rifle fire, staff fire, death, carry, work/gather, build; retarget via BoneMap if needed. Every unit and tier clearly different (gear, helmets: Serpent Guard serpent helmets, Jaffa armor; colors; scale). Fallback only after documented attempts with ≥3 sources.
2. Vortex rework: textured volumetric-looking kawoosh (layered translucent shells, noise swirl, refraction, particle spray, strong bloom, brief room light flash). Event horizon: refraction, moving caustic light on floor/walls, splash ripples.
3. Weather per location, density scales with preset: Abydos heat haze + blowing sand; Chulak mist + pollen; Tollan embers, ash, lava glow; Heliopolis rain, lightning, wet surfaces; Area 51 heat shimmer; SGC dust motes in light beams.
4. Buildings: richer models, 4 age tiers, construction stages, damage states (smoke < 50% HP, fire < 25%), collapse when destroyed.
5. Ships: quality procedural/kitbashed Ha'tak, Prometheus, X-302, Al'kesh, Death Glider, Tel'tak wreck; emissive details, engine glow, readable at RTS distance.
6. Effects: hyperspace windows, rings, bombardment, sky battles, artifact glow, age-up banner/effect, promotion effect.
7. Lighting: SGC reflection probes, SDFGI/SSIL per preset, more decals (scorch, tracks, puddles), fix wide Earth wall shadow.
8. Audio: replace weakest synth sounds with CC0 recordings (e.g. Kenney); new sounds: blast doors, age-up fanfare, artifact secured, rings, hyperspace, capital ship weapons, X-302; balance volumes.
9. Screenshot tour adds: SGC in each age, artifact carried, Area 51, Ha'tak over Chulak, Prometheus vs Ha'tak, ring transport, hyperspace window, weather on every planet, new kawoosh. Look at every image, fix ugly, ≥4 passes.

## 10. Movement overhaul
- Steering: accel/decel, turn rate, no jitter on arrival, no spinning in place.
- Animation sync: walk/run speed matches movement, minimal foot sliding, smooth blends, turning in place.
- Formations: melee/heavy front, ranged behind, workers center; group moves at slowest speed until near target; arrival spreads in formation facing travel direction; stretch: right-drag sets facing.
- Avoidance: no overlap, flow around each other, queue at narrow passages, idle friendlies step aside.
- Pathfinding: fast long paths on 500 m maps (async, cached), repath when blocked, stuck detection (no progress 2 s → nudge + repath).
- Air units bank, vary altitude, strafing arcs; capital ships slow and majestic.
- Camera: smooth accel, better zoom curve (close zoom shows detail), follow selected (Ctrl+F), rotation snaps.

## 11. UI/UX
- Age panel: current age + checklist of next age's requirements with progress; Age Up button on SGC Command.
- Archive screen; Tech Tree screen (both factions, by age; locked/available/researched with requirements).
- Economy overview: Earth production/min, staffing, planet bonuses, income by source.
- Objectives/hints panel ("Bring an artifact home to reach Age II.").
- Save/load: 3 slots + autosave every 5 min; full state (zones, orbits, ships in hyperspace, research, ages, artifacts carried/dropped, veterancy, AI state); load restores exactly.
- Game speed: P pauses; 0.5×/1×/1.5×/2× with + and −; non-conflicting hotkeys, documented.
- Stretch: French language option via TranslationServer + CSV, English default.

## 12. Architecture
- Data files: `ages.json`, `artifacts.json`, `upgrades.json` (lines and techs), `production.json`, `ships.json`, `planets.json` (sizes, bonuses, POIs).
- Area 51 = 6th PlanetZone flagged as Earth sub-location. Orbital layer = logic in GameState, rendering attached to active zone's sky.
- Keep zone switching, env swap, EventBus patterns.
- Perf budget: bigger maps, 400 units, 2 capital ships, weather High → avg ≥ 60 FPS, min ≥ 45. Optimize or document why not.

## 13. Tests (add to suite; all must pass)
- Earth economy: production/min, staffing bonus, upgrade levels, sector unlock grows buildable area.
- Planet bonuses apply when controlled, removed when lost.
- Artifacts: pickup, carrier slowdown, can't attack, drop on death, delivery through gate to Research Lab, duplicate conversion, AI hunts carrier, every age-required artifact has a guaranteed source.
- Ages: blocked when any requirement missing, advances when met, unlocks right content, buildings switch visual tier.
- Line upgrades apply to existing and new units; veterancy ranks apply bonuses.
- Area 51 unlocks in Age III; 30 s transport works.
- Ships: hyperspace time and only to discovered planets; bombard damage and warning; rings down and up; fighter launch; capital battles resolve; ODB hits orbit; Ha'tak can attack Area 51 not SGC; Ha'tak retreats at 25%.
- Movement: 0 stuck after 30 s on cluttered course; overlap below threshold; formation arrival spread within tolerance.
- Save/load round-trip compare at min 20 and min 45.
- AI soak (Normal vs passive, raised time scale): reaches II/III/IV within targets, uses Al'kesh and Ha'tak, player loses ~35–45 min, no idle with resources, memory flat.
- Stress: 500 m map, 400 units, 2 capital ships fighting, weather on; log avg, 1% low, min FPS.
- Input smoke test extended: age panel, archive, tech tree, save/load, game speed.

## 14. Milestones (commit and tag `phase2-mX` after each)
M0 baseline (tag, docs, v1 tests green, hygiene, lore S1–6) · M1 characters + movement + camera + movement tests · M2 Earth economy (sectors, blast doors, production, upgrades, staffing, planet bonuses) · M3 artifacts (sites, salvage, wrecks, carry/drop/deliver, Archive, AI guard/hunt) · M4 four ages both factions (requirements, age panel, building tiers, age-up effects, unit availability, AI aging) · M5 unit lines, techs, veterancy + AI using them · M6 bigger planets (sizes, chunked terrain, POIs, map edges, perf) · M7 Area 51, ships, orbital layer + AI · M8 visual/audio polish (vortex, weather, ships, effects, buildings, audio, screenshot passes) · M9 UX (tech tree, economy overview, objectives, save/load, game speed, stretch French) · M10 balance, QA, standalone Windows export attempt (matching export templates from GitHub releases into `tools/`, export to `builds/`, skip if it fails), `PHASE2_REPORT.md`.
Update the AI as each system lands. If time runs short, finish and verify the current milestone before starting the next.

## 15. Definition of done
Launches via `run_game.bat` with no errors; v1 recoverable via tag. SGC grows (sectors, blast doors, production with upgrades and staff; offworld bonuses on top). Artifacts found, carried, dropped, fought over, delivered through the gate; Archive shows them; each unlocks something. 4 ages per faction needing resources, artifacts and conditions; dramatic age-up; buildings change per age. Tier II/III upgrades with new names and looks; general techs; veterancy chevrons. Area 51 opens in Age III. Age IV unlocks X-302 and Prometheus (need artifacts and research). Orbital layer: hyperspace, bombard, rings, fighters, space battles, Ha'tak threat to Area 51. Real animated characters. Smooth movement with formations, nothing stuck. Reworked kawoosh/event horizon. Weather on every planet. Map edges fixed. Bigger planets with POIs; perf budget met or explained. AI ages, upgrades, hunts carriers, uses Al'kesh and Ha'tak, challenging but beatable on Normal. Save/load and game speed work. All tests pass (v1 updated + logged, plus Phase 2). `PHASE2_REPORT.md`: launch, new controls, what's new with `qa/showcase/` screenshots, known issues, measured perf, AI soak results, top 5 next steps (e.g. SG-1 heroes, Tok'ra/Asgard/Tollan diplomacy, more planets, campaign).

## Session notes (not from the brief)
- The repo is public at github.com/Couentinev2/Stargate-RTS (MIT code licence, README with fan disclaimer). Commit locally; pushing is the owner's call.
- Commit attribution line: `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.
