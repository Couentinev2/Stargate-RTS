# STARGATE: POINT OF ORIGIN — Overnight Build Brief (condensed copy of the owner's brief)

Autonomous build of a playable, good-looking 3D RTS prototype inspired by Stargate SG-1 S1–2, AoE IV style, Godot 4.
Re-read this with `docs/PROGRESS.md` after any context reset.

## 0. Operating rules
1. Never ask questions / wait. Unclear -> simplest option, log in `docs/DECISIONS.md`.
2. Stay inside the project folder. 3. No accounts/keys/paid assets.
4. Git: commit after each milestone and working feature; latest commit must run.
5. Keep `docs/PROGRESS.md` current (done / in progress / next / known bugs).
6. Priorities: runs & playable > looks good (HARD requirement) > feature count.
7. Don't stop at first playable; go through all milestones, then polish until Definition of Done.
8. Only CC0/OFL/permissive assets, listed in `CREDITS.md`. No show rips. Stargate props built procedurally.
9. Time-box: after 3 failed approaches take the simpler path and log it.

## 1. Tech
Godot 4.x stable standard build in `tools/godot/`, Forward+, statically typed GDScript. Balance data in `data/*.json`.
`run_game.bat/.sh/.command` launch with bundled binary (double-click).
Layout: project.godot, assets/, data/ (units, buildings, planets, upgrades, research), scenes/, scripts/ (autoload, units, buildings, ai, ui, world), shaders/, tests/, qa/screenshots/, docs/ (LORE, DESIGN, DECISIONS, PROGRESS), tools/godot/.

## 2. Lore (M1)
`docs/LORE.md` with sourced facts, "verify" flags. Era S1–2 only; anachronisms logged in DECISIONS.

## 3. Game design
### 3.1 Loop
Small SGC base on Earth; dial gate to other planets; scout, gather, build FOBs; fight Apophis; ally with Abydos; destroy Apophis's stronghold on Chulak. 5 planets, all simulated simultaneously. Out of scope: heroes, multiplayer, campaign, space, save/load.

### 3.2 Planets
1. Earth (SGC only) ~120x120 m underground cutaway: concrete, blast doors, hazard stripes, fluorescent light, Gate Room centre with control-room window + dialing computer. Buildable floor ~50x50 surrounded by rock walls = Materials nodes; mining expands base. No naquadah. "Pentagon funding" Supplies trickle growing per controlled planet.
2. Abydos ~300x300 desert: dunes, pyramid with gate at entrance plaza, walled city Nagada, rich naquadah, cartouche ruins, heat haze, blowing sand. Starts Neutral; alliance target.
3. Chulak ~300x300: lush forest, hills, lake, Jaffa village, Apophis's temple/palace near gate, mist. Goa'uld AI starts here developed. Address unknown at start.
4/5. ~220x220 each, canon S1–2 worlds, visually distinct. One has small garrisoned Goa'uld naquadah outpost; other unclaimed, rich, ancient ruins one-time bonus (+300 Mat +100 Naq). Both addresses unknown at start.
Addresses: 6 glyphs + origin. Known at start: Earth, Abydos.

### 3.3 Resources
Supplies, Materials, Naquadah. Workers carry 10, return to nearest drop-off. Supplies: finite groves/caches, infinite slow Field Kitchen / Slave Fields, Earth trickle. Materials: trees, rocks, Earth walls. Naquadah: veins on Abydos + 2 extra planets, small near Chulak. Start: Tau'ri 300/300/0; Goa'uld 400/400/100 + developed base.

### 3.4 Pop
Max 200 per faction. Command buildings +10 (Palace +15), housing +10. Units 1–3 pop.

### 3.5 Units
Tau'ri: Engineer (worker 50/0/0, pop1, hp60, light, dmg4, r8, cd1.5, spd4.5; SGC Command/FOB) · Rifleman (60/20/0, pop1, hp100, light, dmg8, r18, cd0.8, spd4.5; Barracks) · Heavy Weapons (80/50/0, pop2, hp150, light, dmg14, r16, cd1.6, spd3.8, 2.5 m splash; Barracks) · Missile Team (70/70/10, pop2, hp90, light, 45 air/30 bld/6 inf, r26, cd3.5, spd4.0; Armory).
Goa'uld: Slave Laborer (40/0/0, pop1, hp50, no attack, spd4.2; Palace/Garrison) · Jaffa Warrior (60/30/0, pop1, hp140, medium, dmg14, r14, cd1.6, spd4.2; Training Grounds) · Serpent Guard (100/60/25, pop2, hp220, heavy, dmg18, r14, cd1.4, spd4.0) · Death Glider (0/120/60, pop3, hp180, air, dmg20, r10, cd1.0, spd14, small splash; Glider Pad).
Modifiers: small arms x0.6 vs heavy; Heavy Weapons x1.5 vs heavy, x2 vs buildings; staff x1.5 vs buildings. Air: Missile full, Rifleman/Heavy x0.5, others cannot.

### 3.6 Buildings (2 m grid)
Tau'ri: SGC Command (Earth, prebuilt; drop-off, Engineers, +10, Iris, MALP) · FOB (offworld, 1/planet, within 40 m of gate; 100S/200M; drop-off, Engineers, +10, claims planet) · Quarters 75M +10 · Supply Depot 75M · Field Kitchen 60M (infinite slow Supplies, 1 worker) · Barracks 150M · Armory 175M/25N (Missile Team, upgrades) · Research Lab (Earth only) 150M/50S · MG Nest 100M (400hp, 8dmg, r20, cd0.4).
Goa'uld: Palace of Apophis (Chulak prebuilt; +15) · Garrison Outpost (offworld command) · Slave Quarters · Storehouse · Slave Fields · Jaffa Training Grounds · Glider Pad · defensive emplacement (staff cannon or guard obelisk).
Upgrades (M8): 3 per faction (Body Armor +20% inf HP, Improved Ammo +15% small arms, Naquadah Explosives +25% Heavy/Missile; Goa'uld equivalents).

### 3.7 Stargate
One gate + DHD per planet (Earth: dialing computer). Two activation modes: (a) select gate/DHD -> Dial -> dial dialog; wormhole open -> select units, right-click horizon; Close Gate button. (b) select units, right-click gate, pick destination; they gather beside gate outside kawoosh zone, go through single-file when stable.
Dial dialog: discovered addresses (glyphs, name, stage, owner colour); DHD 39-glyph pad (stretch) – unknown -> "Chevron seven will not lock."
Sequence: outgoing dial 5–6 s (inner ring spins, top chevron moves, chevrons 1–7 light with clunk, subtitles "Chevron one encoded…" … "Chevron seven locked!", DHD lights / Earth red warning lights) -> kawoosh (kills anything in zone; red ground marker while dialing; pathing/AI keep clear) -> open (shimmer, flicker blue light, hum, splash ripple per unit; arrivals step out and go to rally) -> incoming: chevrons light without ring spin; Earth klaxon "Unscheduled offworld activation!" -> shutdown (collapse to centre, chevrons dim in reverse, hum winds down) -> cinematic camera first dial per session (skippable, setting, never in combat).
Rules: one-way, open 60 s game time; busy gate can't be dialed, requests queue. Both factions share gates; AI travels the same way.
Iris: non-player wormhole to Earth -> alert + klaxon, iris auto-closes (toggle, default on); enemies die on it (thud + message); player's units auto-send IDC.
MALP: "Send MALP" 50 Materials from any player-controlled gate; reveals planet summary + 30 m radius at destination gate for 60 s; stays as destroyable object.
Galaxy map (Tab/M): starfield/nebula shader, 5 planets with atmosphere glow, owner ring, status icons, dotted lines between known addresses; click = jump camera; with units selected can dial from it.

### 3.8 Discovery
Big moment each: alert + sound, planet fades into galaxy map, added to dial dialog.
1. Trace incoming Goa'uld wormholes to Earth or any gate where player has units/MALP/FOB: "We traced the dialing address!" (normally reveals Chulak).
2. Exploration: unit reaching Abydos cartouche reveals planet 4 and unlocks "Translate the Cartouche"; reaching ruins on planet 5 gives bonus; MALP/units advance stage.
3. Research Lab (Earth), `data/research.json`, one at a time with progress bar: Analyze Goa'uld Dialing Logs (300/200/0, 120 s -> Chulak); Translate the Cartouche (needs cartouche visited; 200/100/25, 90 s -> planet 5).
Stages: Unknown -> Address known -> Scouted (MALP) -> Explored (units).

### 3.9 Control & Abydos
States: Unexplored, Neutral, Tau'ri, Goa'uld, Contested, Allied. Control = command building there and enemy has none. Each controlled planet adds Supplies/min to Earth funding.
Abydos: Nagada non-attackable village with NPCs. Ally: build FOB then repel first Goa'uld raid on Nagada or gift 300 Supplies. Allied: Naquadah trickle, Nagada drop-off, militia NPCs. If Goa'uld conquer (FOB destroyed + Garrison built): trickle goes to them, "Abydos has fallen".

### 3.10 AI (scripts/ai/, 3 layers)
Difficulty: Easy x0.8 res, first raid ~8 min, decide 3 s, no focus/late retreat. Normal x1.0, 6 min, 1 s, yes/yes. Hard x1.3, 4 min, 0.5 s, yes/yes + two fronts.
Strategic (5–10 s): build order per difficulty, balance slaves, housing before cap, rebuild, expand to naquadah planets; knowledge by sight only on Easy/Normal, scouts through gate, remembers last known strength; counters composition (many Missile -> fewer Gliders; many Riflemen -> Serpent+Gliders; many Heavy -> Gliders + Jaffa mass); target scoring (value vs known defence, prefers undefended outposts/workers, contests Abydos); harassment raids + main assaults (gather at Chulak gate, attack when strength >= 1.3x known defence, send whole army together, escalate); adapt after failure; defend home (recall + reinforce); Hard two fronts; occasionally dials Earth (iris kills).
Tactical (per squad 0.5–1 s): formation Serpent front / Jaffa behind; glider strafing runs; focus fire low-HP/high-threat (gliders avoid Missile Teams, Jaffa focus Heavy); retreat when ratio < ~0.6 to gate and go home; pull back damaged, Jaffa regen out of combat; don't chase into MG nests without force.
Micro: auto-acquire, retaliate, no idle under fire, no blobbing.
No map-hack on Easy/Normal. F9 AI debug overlay (goal, target, strengths, squad states). Must progress 30+ min without getting stuck.

### 3.11 Win/loss & flow
Win: destroy Palace + all Goa'uld command buildings. Loss: Goa'uld control all 4 offworld planets for 3 continuous minutes (Kinsey shuts programme) or SGC Command destroyed.
Flow: main menu (New Game + difficulty, Settings, Quit) -> settings (graphics Low/Med/High/Ultra, volume, edge-pan, UI scale) -> loading screen with lore tips -> Hammond-style briefing -> play -> pause (Esc) -> end screen stats (trained, lost, gathered, planets held, time).

## 4. Controls
Pan WASD/arrows/edge/MMB drag; zoom wheel; rotate Q/E; Home reset; LMB select, box-drag; Shift add; double-click selects all visible of type; RMB contextual (move/attack/gather/build/repair/enter gate); Shift+RMB queue; A attack-move; S stop; H hold; Delete; Ctrl+1–9 groups, 1–9 recall, double-tap jumps; Tab/M galaxy map; F1–F5 planets; Space last alert; command-card hotkeys shown.
Buildings: ghost preview green/red, grid snap, R rotate, Esc/RMB cancel; training queue up to 5; rally point by RMB.
Units: formation offsets; idle workers auto-return to task; idle-worker button (period).
Combat: focus fire, attack-move, hold, stop, shift waypoints; stances Aggressive (default soldiers) / Defensive / Hold Fire; always fire back; workers flee to nearest command building when attacked (toggle). Cover (stretch). Feedback: hit effects, flash, minimap ping + alert when attacked off-screen, death effects.

## 5. UI (themed, not default Godot)
Top bar: resources, pop x/200, planet name, clock, galaxy map btn, menu btn. Bottom-left minimap (terrain, dots, fog, camera frustum, click to move). Bottom-centre selection panel (single: portrait/icon, HP, stats; multi: icon grid with HP bars). Bottom-right command card 3x5 with icons, hotkeys, tooltips with cost. Left: alert stack (click to jump, sound). Tau'ri theme: navy/olive panels, stencil headings, yellow accents, thin technical lines. Goa'uld elements gold/obsidian/bronze ornamental. OFL fonts; own or CC0/CC-BY icons; readable at 1080p/1440p; UI scale.

## 6. Visual bar (HARD)
Stylized realism readable at RTS distance; strong faction colours (Tau'ri olive/tan/blue; Goa'uld gold/black/bronze, orange plasma). Never ship: grey default materials, untextured primitives, flat lighting, default UI theme, obvious tiling, indistinguishable units.
Per-planet WorldEnvironment (sky, AgX/Filmic, glow, SSAO, SSIL, SDFGI optional High/Ultra), volumetric fog (Abydos dust, Chulak mist, Earth lamp haze), colour grading, DirectionalLight soft shadows tuned for RTS; Earth many omni/spot lights.
Terrain: noise heightmap + hand-shaped features; splat shader 3–4 PBR sets (ambientCG/Poly Haven), triplanar cliffs, macro variation, path/scorch decals. MultiMesh vegetation with wind sway, visibility ranges. Chulak lake water shader.
Stargate centrepiece: procedural ring, spinning glyph track, 9 chevrons with emissive; event horizon shader (ripples, fresnel edge glow, refraction, blue light); 1 s kawoosh vortex (mesh + particles, bloom flash); ripples on enter/exit; ring ease-in/out with overshoot; top chevron slides and locks; incoming differs (no spin); shutdown implosion; DHD buttons glow, dome pulses; Earth rotating red lights + steel iris spiralling with metallic sound and impact flash. Sound for every stage (CC0 or synthesized).
VFX: staff bolts (orange plasma, trails, sparks, scorch), gunfire (muzzle flash, tracers), glider strafing with banking + engine glow, explosions, construction scaffolding + rising mesh, destruction collapse/smoke/rubble, dust on Abydos, selection circles, billboard health bars, hover outline.
Models: CC0 animated humanoids if available, else stylized primitives with procedural animation (log decision); 8 distinct unit identities. Buildings/props self-modelled with PBR materials.
Audio (M8): CC0 or synthesized SFX, ambient loop per planet, no show audio.
Screenshot review loop: at least 3 review-and-fix passes.

## 7. Architecture
All 5 planets in one world: `PlanetZone` Node3D far apart (5000 m), each with terrain, nav, resources, units, buildings, gate, fog grid, environment preset. Gate travel teleports. Only active zone rendered / positional audio. Autoloads: GameState, EventBus, DataDB, AudioManager, Settings. Units: Node3D (no physics), state machine (Idle, Move, AttackMove, Attack, Gather, ReturnCargo, Build, Repair, EnterGate, Dead), spatial hash target lookup staggered 0.2–0.3 s. Combat: hitscan bullets w/ tracers, short projectiles for staff/missiles, armor modifiers from data. Nav updated on building placed/destroyed/wall mined. Fog: per-planet 2 m grid every 0.2 s -> ImageTexture sampled by terrain; hide enemies outside vision. Perf target 60 FPS (min 45) with 400 units.

## 8. QA
1. `godot --headless --path . --import` then `--quit-after 120`; any SCRIPT ERROR / Parse Error / failed load is a blocker.
2. `tests/run_tests.tscn` headless, exit 0 = pass. Covers: gather; placement validity + construction; training queue + pop cap; combat kills, armor mods, air targeting; gate dialing/travel, iris closed vs open; cartouche unlock; planet control change on command-building death; AI eco+military progress over ~5 sim min and a raid; discovery (trace reveals Chulak, cartouche reveals planet 4, research reveals, undiscovered can't be dialed); kawoosh kills in zone and one-step dial waits outside; AI intelligence (outnumbered 2:1 squad retreats; recall when Chulak attacked; composition shifts after many Missile Teams; focus fire on Normal; AI defeats passive player within ~40 game min on Normal; never idle > 60 s with resources); win/loss detection.
3. `-- --screenshot-tour`: each planet from 2 angles, big battle, kawoosh, event horizon, galaxy map, main menu, HUD with selection -> `qa/screenshots/`, then quit.
4. Look at the screenshots, write honest notes in PROGRESS.md, fix; repeat >= 3 times.
5. `tests/stress_battle.tscn` 200 v 200, log avg/min FPS.
6. Soak: 30-min simulated game at raised time scale, no errors, AI not stuck, memory stable.

## 9. Milestones (commit each)
M0 setup · M1 lore+design (LORE.md, DESIGN.md) · M2 core RTS on Abydos looking good · M3 combat + all 8 units + all buildings · M4 5 planets, gates, galaxy map, iris, MALP, ruins, discovery, Earth rock walls · M5 AI + combat control + F9 overlay + playtest tuning · M6 game flow + UI + minimap + alerts + fog · M7 visual polish (screenshot loop x3, VFX, vegetation, presets) · M8 audio, alliance, upgrades, balance · M9 final QA, `MORNING_REPORT.md`, optional export.

## 10. Definition of Done
- run_game.* starts at main menu, no console errors.
- New Game on Normal playable to victory or defeat across 5 planets.
- All 8 units work, 200 pop cap, 3 resources gathered and spent.
- Gate sequence works and looks great (ring spin, chevron locks with callouts, deadly kawoosh, shimmer, ripples, shutdown).
- Both activation modes, dial dialog, travel, iris, MALP, galaxy map.
- Start knowing only Earth+Abydos; Chulak, planet 4, planet 5 discoverable via traces, cartouche, lab.
- Focus fire, attack-move, stances, hold position.
- AI builds, trains, scouts, counters, harasses, assaults through gate, retreats, defends home; challenging 30+ min, not stuck.
- Every screenshot in qa/screenshots looks good.
- All tests pass; stress meets FPS target or report explains.
- MORNING_REPORT.md: how to launch, controls cheat sheet, what's implemented, known issues, measured performance, best screenshots embedded, top 5 next steps.
- LORE, DESIGN, DECISIONS, PROGRESS, CREDITS complete; clean git history.
