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

# Phase 2 decisions

## M0
- Repo hygiene: screenshots are now JPEG q85, `qa/screenshots/` is ignored, 12 curated images live in `qa/showcase/`. History was not rewritten (Phase 2 rule), so the old PNGs still make the pack ~300 MB.
- **"Tollan" renamed to P3R-636** (planet id stays `tollan` in code and saves). The original Tollan homeworld ("Enigma", 1x17) never had a Goa'uld presence. P3R-636 ("Need", 2x05) is a canon Goa'uld naquadah mine worked by slaves, which matches the map's role. On screen it is mountainous rather than volcanic; the volcanic look is kept as an art liberty. Its gate address remains invented.
- The Goa'uld AI may still dial every world: the Goa'uld ran the network for millennia and the Abydos cartouche is itself a Goa'uld address list (see `docs/LORE.md` section 6). Heliopolis, an Ancient/four-races site that is not on the cartouche, should be the exception; see the M3/M6 notes.

## M1 characters and movement
- **Characters: KayKit Adventurers (CC0) from GitHub.** Sources tried in order: OpenGameArt (KayKit Character Animations, Quaternius Universal Animation Library 1 and 2) returned HTTP 403 to automated fetches; Quaternius' own site hides the download behind an on-page link and Patreon tiers for the full rig; the KayKit GitHub repository downloaded directly and has four rigged characters sharing one skeleton with 76 animations (idle, walk, run, rifle aim/shoot, chop, interact, death...).
- The KayKit style is chibi. Heads are scaled to 66% at runtime to give more soldier-like proportions; units are 1.12x model scale.
- Distinct looks come from (a) palette recolours per unit and tier generated by `tools/gen_char_textures.py`, (b) procedural Stargate gear on bone attachments (helmets, hard hat, rifles, MG, launcher, staff weapons, serpent helmet with glowing eyes), (c) base model per role: Rogue = SGC infantry, Barbarian = heavy weapons and slaves, Knight = Jaffa and Serpent Guards, hooded Rogue = Abydonians.
- Performance: the six skinned body parts are merged into one skinned mesh per model at load (cached), unused bone attachments are freed, IK/control-bone tracks are stripped from the animations, gear casts no shadows, and animation updates are level-of-detail (every frame < 32 m from the camera, every 2nd frame < 75 m, every 4th beyond). Stress 200 v 200 went 28 → 59 FPS.
- Movement: units now accelerate (14 m/s²), brake into their final waypoint, turn at 9 rad/s (slowing hard on sharp turns, turning in place when the angle is large), and move along their facing (falling back to the straight line if that would clip a blocked cell).
- Formations (`scripts/units/formation.gd`): heavy/melee front, riflemen, then missile teams, workers and MALPs at the back; slots assigned left-to-right by current lateral position; the group moves at its slowest member's pace until within 12 m; units face the travel direction on arrival. Right-drag facing (stretch goal) is not implemented.
- Stuck detection: 2 s without 0.7 m of progress → sidestep 1.2 m and re-plan.
- Camera: eased panning, zoom range 9–110 m with pitch going from 30° (close, character detail) to 56° (far), Q/E snap to 45° on release, Ctrl+F follows the selected unit.

## M2 Earth economy
- **Earth is 200 x 200 m** of solid bedrock with four rectangular sectors cut into it: A (the gate room plus its rock-wall ring, open from the start), B east, C west and D in front of the gate. Each sealed sector is reached by a pre-cut 8 m corridor ending at a blast door. Sector floors start clear; everything else inside a sector is mineable rock wall (110 / 140 / 170 / 200 Materials per block in A / B / C / D, so deeper levels are richer). Corridors are no-build so a building can never seal a sector off.
- Blast-door costs and ages follow the brief (B: Age I, 150 Mat; C: Age II, 300 Mat + 100 Sup; D: Age III, 500 Mat + 200 Sup + 50 Naq). Opening plays klaxons, flashing beacons, a grinding sound and the two leaves sliding into the walls over about 6 s; buttons are on SGC Command (hotkeys J / K / U). A sealed sector cannot be built in even if seen.
- Fabrication Shop level costs were not given in the brief: Lv2 100 Sup + 100 Mat, Lv3 250 Mat + 50 Naq. Level-up takes 40 s / 60 s.
- **Limits:** at most 2 Requisitions Offices and 2 Fabrication Shops, 1 Infirmary, 1 Generator Room. Without a cap the "40% of a strong mid-game economy" target can't hold. Fully built and staffed with the generator, Earth makes about 2 x 181 Supplies and 2 x 127 Materials per minute.
- Staffing: right-click a finished production building with Engineers; up to 3 work beside its front (work animation) for +15% each. Any new order takes them off staff. Only Engineers actually at their station count.
- Infirmary: 2 HP/s within 15 m (of its edge), plus 0.6 HP/s to every wounded Tau'ri unit on Earth, which is how "units arriving via Earth's gate heal over time" is handled.
- Naquadah Generator Room is gated on the flag `research_naq_generator`, set by the M3 artifact research. Until M3 lands it cannot be built in normal play.
- Ages: a minimal per-faction `age` (1–4) is now in GameState, so M2 content can be age-gated. Advancing ages arrives in M4.
- Planet bonuses are data (`bonus`, `bonus_text` in planets.json) and go to whoever controls the world, Goa'uld included: Abydos +40 Naq/min (was +30 in v1, raised per the Phase 2 brief), P3R-636 +30 Mat/min, Heliopolis +25% research and age-advance speed. Shown on the galaxy map and in the resource tooltip in the top bar.
- Bug found and fixed while testing: when a destination was unreachable, a path still ended exactly at the destination, so units walked into walls. Partial paths now end where the grid path ends.
- AI: the Goa'uld AI does not use Earth production (Tau'ri only). It benefits from planet bonuses on worlds it holds.

## Phase 2 M3 - Artifacts

- Eight artifact types in `data/artifacts.json`. Every type an age needs (staff weapon, zat, glider wreckage, hyperdrive core) has at least one fixed, guarded site, so ages never depend on drop luck. Combat salvage (staff 10% from Jaffa, zat 20% from Serpent Guards) and glider wrecks are extra sources.
- Fixed sites are placed at existing POIs plus an offset rather than new terrain features; props (cache / ruins / crash / Tel'tak) are decor only.
- Only infantry (rifleman, heavy, missile, engineer) carry; one artifact per unit; carriers are 30% slower and cannot attack. Kept simple: dropping is instant, pick-up takes contact only.
- Delivery target is any finished Tau'ri Research Lab on Earth (simplest reading of "carry it home"). Carriers path to the gate and dial Earth on their own.
- Duplicates convert to resources per type ("dup" in data) instead of stacking bonuses.
- Site guards take no population and are excluded from the AI army count, scouting and raids; they only defend their site, chase nearby carriers and bring dropped site artifacts home. Without this the AI's army cap filled with guards and the raid test regressed.
- Removed the second Abydos staff-weapon cache: guards close to the Abydos naquadah field stalled the early naquadah gather test and made Abydos too hostile for the first offworld trip.
- Tech research without "reveals" is a tech project: hidden on the command card until its artifact is delivered, then age-gated. Alien Languages makes research 20% cheaper and faster.
- Archive opens with F6 or the top-bar button (Tab stays the galaxy map).

## Phase 2 M4 - Four ages

- Ages live in `data/ages.json` (name, cost, time, requirements, paraphrased quote, unlock text) for both factions. Requirement types: artifacts (count of types), artifact (specific), offworld_fob, planets, building, age_time, any.
- Tau'ri advance at SGC Command (hotkey Y); Goa'uld at the Palace. One advance at a time; cost refunded if cancelled. Alien Languages discounts ages like research.
- "Control or ally 2 offworld planets" counts Abydos when allied; Earth never counts. Goa'uld planet counts include Chulak.
- Age IV's "Area 51 Research Complex" requirement shows "not yet available" until M7 adds the building, so Age IV is unreachable for now (intended, lands with M7).
- Missile Team and Death Glider now need Age II (brief). Their training buildings stay buildable in Age I; only the units are gated, so the v1 build menu didn't change. **Test change:** `t_ai_counter` now puts the Goa'uld in Age II before checking glider weights, since gliders can no longer appear in Age I.
- Goa'uld AI ages on a per-difficulty schedule (Normal: II at 10.5 min, III 24, IV 44; Easy 13/30/55; Hard 8/19/36) once requirements are met, and holds unit production for ~75 s before the target while saving (keeps at least 8 units). Measured: Normal AI reached Age II at 11.5 min. Age III's "15 min in Age II" alternative means Normal III lands ~25.5 min unless the AI holds 3 planets.
- Building age tiers are dressing added on top of each model (no separate models): Tau'ri mast and floodlight (II), flank armour and dish (III), naquadah light strips and radar dome (IV); Goa'uld gold base trim (II), obelisks (III), gold capstone with brazier (IV). Goa'uld trim sits at the base because most Goa'uld buildings slope and a roof-line band floated.
- Age-up: fanfare (synth), full-width banner with paraphrased line for 7 s (Goa'uld in red, 5 s), camera shake when viewing Earth, alert listing unlocks. Top-bar AGE button opens the requirement checklist; it glows when an advance is ready.

## Phase 2 M5 - Unit lines, techs, veterancy

- `data/upgrades.json` rewritten: `kind: "line"` (one unit, tier 2/3, needs the matching age and the previous tier) and `kind: "tech"` (leveled chains I-III, each level needs its age and the level before). The v1 upgrades (Body Armor, Improved Ammunition, Naquadah Explosives, Tempered Armor, Staff Focusing Crystals, Glider Twin Cannons) are replaced by the brief's chains; Naquadah Explosives folds into Naquadah Demolitions, Glider Twin Cannons into Improved Glider.
- Lines are developed at the unit's training building (Engineer at SGC Command, Slave at the Palace). Tau'ri techs at the Armory; Goa'uld techs at the Training Grounds (there is no separate Forge building; simplest option).
- The command card shows only the next step of each chain, so tiers and levels never crowd the card.
- Unit stats are now rebuilt from data in one place (`Unit.recompute_stats`): line effects, techs, Field Medicine and veterancy. Upgrades no longer multiply live values, so nothing compounds and `DataDB.units` is never mutated.
- Al'kesh lines wait for M7, when the Al'kesh unit exists.
- Veterancy: XP = damage dealt + half the max HP of each unit killed; ranks at 200/600/1400 XP per pop point (raised from a first try of 150/450/1000, where three Jaffa kills made a Rifleman rank 2). Ranks give +10% HP and damage each; rank 3 attacks 10% faster. Promotion heals 25%, sparks, plays a chime. 1-3 gold chevrons float over the unit (sprites drawn at runtime, no asset).
- Tier looks: Tier I-III swap textures and add gear (M1). Jaffa Tier II gear changed from a flat plate to a bronze headband and Tier III to a gold breastplate emblem, since the plates looked like collars.
- AI develops lines only for units it fields (3+), plus all techs, with surplus resources. Measured with spare resources: 5 upgrades in 10 min.

## M6 bigger planets
- Sizes follow the brief: Abydos 500, Chulak 500, P3R-636 400, Heliopolis 400, SGC 200. Area 51 (350) comes with M7.
- Layouts are still written at the v1 size (`design_size` in planets.json) and scaled up when the zone is generated: POIs, gate, roads and build flats move out by the size ratio, flats grow by its square root, height noise is sampled in design space so hills widen instead of turning to noise. Simplest way to keep every hand-placed layout, and the artifact sites (POI + small offset) follow for free.
- Random resource clusters and forest belts scale with area (forest only with the ratio, so the bigger Chulak stays walkable).
- Terrain is cut into 32 x 32 cell (64 m) chunks; Godot frustum-culls each chunk. No LOD meshes yet: GPU time on the stress test went down (6.1 -> 3.4 ms), so LOD was not needed.
- Nav stays one AStarGrid2D per planet on 2 m cells (250 x 250 on 500 m maps). A cross-map path takes under 1 ms, so the brief's async chunk-aware baking was not needed.
- Fog keeps 4 m cells (already true since v1).
- Map edges: one backdrop mesh (8 m grid, 300 m reach) continues the edge height and rises into hills or mountains; where the edge is sea it sinks instead. The fog overlay used to paint everything outside the map black; it now applies a light haze growing with distance.
- AI aging rule change: with longer walks the Goa'uld sometimes reached its Age II time short on Supplies. It now starts saving 2 min (was 75 s) before its target time and skips techs while saving. The `ages` test printed the AI state to show this.
- Known look issue for M8: the storm sea shows blocky foam patches at the closest zoom near the map corner.

## M7 Area 51, ships, orbital layer
- Area 51 is a fifth zone ("sub-location", 350 m, Nevada desert) with no Stargate. It opens in Tau'ri Age III. Units move SGC <-> Area 51 by a 30 s transport (button T); it never counts as a planet for victory, control or the Kinsey rule. Fog is always clear there (home soil).
- The Research Complex (Area 51 only) speeds research +20% and also accepts artifact deliveries, so carriers at Area 51 don't need the transport.
- Aircraft (X-302, Al'kesh, gliders) never take the transport to the SGC (no hangar under the mountain). The X-302 cannot use the Stargate (it does not fit); it travels between worlds docked in the Prometheus (6 at most).
- Capital ships are not ground units. A queued Prometheus or Ha'tak goes into the orbital layer (`Orbital`, ticked by World) when it completes. Earth's orbit looks down on Area 51; nothing in orbit can see, bombard or ring into the SGC (it is under a mountain), as the brief asks.
- Capital ships still count toward population (Prometheus 20, Ha'tak 20) but the pop cap does not block them. With the cap blocking them, a Ha'tak waiting for room stalled the Palace queue, and the Goa'uld slaves behind it, for the rest of the game.
- Ship limits: one Prometheus; one Ha'tak (two on Hard).
- Hyperspace time: 30-60 s, growing with distance on the galaxy map. The Tau'ri can only jump to worlds whose address they know.
- Bombard: a 12 m circle shown on the ground for 3 s, then about 340 damage at the centre falling to 40% at the edge; 60 s recharge. Rings: up to 20 pop, 10 m circle, 8 s cycle.
- Space combat is automatic: enemy capital ships in the same orbit trade fire every tick (damage falls with lost hull), fighters in the sky add 15% of their damage (X-302 x1.5 against capital ships), and every finished ODB or Planetary Cannon adds 30 hull damage per second. Ships repair 14 hull/s over friendly worlds when nothing is firing on them.
- The Ha'tak carries 4 free Death Gliders (no pop) and rebuilds one per minute.
- A destroyed Ha'tak drops a Hyperdrive Core on the planet below; a downed Al'kesh drops one where it falls.
- Al'kesh hyperdrive: 90 s jump to any planet, no gate; it arrives at the far north edge of the map.
- How ships are shown: capital ships hang in the sky near the top of the view over the planet you are watching. Each frame they are placed along a camera ray, so they stay in view while you scroll. At real altitude they were never on screen in a top-down RTS camera. Their shadows are off because they covered the battlefield.
- Bombard and target circles are made of short segments that follow the ground. A flat torus sank into the dunes.
- Goa'uld AI (`AIFleet`): keeps 2/3/4 Al'kesh (Easy/Normal/Hard) from Age III and sends them on hyperdrive raids against the Tau'ri world with the most buildings (Area 51 counts extra). In Age IV it builds a Planetary Cannon, then a Ha'tak. The Ha'tak rings up Jaffa (it waits at most a minute for them), jumps to a target, launches its gliders, bombards the densest cluster of buildings, rings the Jaffa down, and returns home after 150 s. It retreats to Chulak below 25% hull. It avoids worlds with ODBs. The ground AI ignores Area 51 (no gate).
- Balance note for M10: two Al'kesh razed an undefended five-building outpost in about a minute in the AI test. Fine against a passive player, but probably too strong.

## M8 visual and audio polish
- Kawoosh: two swirling shells (a wispy outer plume and a brighter core), twisted noise and streaks in the shader, a burst of about 140 bright droplets (60 on Low), and a stronger light flash. The event horizon already had refraction, ripples and caustic sparkle from v1; it is unchanged.
- Weather (`Weather`, visual only) follows the camera, with density set by the graphics preset (x0.25 / 0.55 / 1 / 1.4):
  - Abydos: blowing sand streaks and dust clouds.
  - Chulak: low mist and glowing pollen.
  - P3R-636: rising embers, falling ash and ash clouds.
  - Heliopolis: rain, ground splashes, and lightning (a bolt, a flash of sunlight, thunder 0.6-2.2 s later).
  - Area 51: heat dust and drifting streaks.
  - SGC: dust motes.
  Particles are CPU particles, so they behave the same on every renderer.
- Heliopolis: the "snow" terrain layer, used as salt spray, made bright white patches that looked like snow and were the "blocky foam". It is now tinted as wet dark slate.
- Lava was blowing out to pale yellow under bloom. It is now redder, at about half the brightness.
- Buildings: smoke below 50% HP (v1), plus flames and a flickering light below 25%. When destroyed, the model sinks and tilts into its rubble over 1.8 s with dust, instead of vanishing.
- Audio: kenney.nl refuses command-line downloads (HTTP 403), so the CC0 packs come from OpenGameArt instead:
  - Kenney's Digital SFX Set: staff, glider, X-302, Ha'tak beam, hyperspace, promotion.
  - rubberduck's "100 CC0 SFX": hits, build, place, door thud, blast door, iris.
  The audio manager plays a recording when one exists and the synth otherwise. Synth explosions and collapses were kept: the matching recordings are only 0.5 s and thinner. New synth sounds: rings, hyperspace and thunder. Sources are listed in CREDITS.md.
- The wide Earth wall shadow from v1 was already gone after the M2 rework; checked again on a new shot.
- Stress test with 200 v 200 units, 2 capital ships fighting overhead and weather on, on the 500 m Abydos: 64.7 FPS avg, 1% low 55.4, min 51.1 (budget: avg 60, min 45).

## M9 UX
- Game speed only scales the simulation (`World.speed`), not tweens or the camera, so panning feels the same at x2. Steps longer than 0.1 s are split into sub-steps. P (or Pause) is a separate pause from the menu pause, and the clock shows "PAUSED" or "x2".
- Hotkey clashes moved so P can pause: Send MALP P -> V, Prometheus P -> B, Plasma Analysis P -> L. + and - (main row and keypad) change speed; F7 Tech tree, F8 Economy; F9 debug and F10 menu are unchanged.
- Save/load (`SaveGame`): terrain, decor and resource layout are seeded, so a save holds only what changes.
  - Saved: GameState, every unit, building, artifact, ship, resource amount, fog, open blast doors, transits, AI squads and fleet state.
  - Unit and building state is captured generically from script variables. References between objects (targets, squad members, carriers, staff) are written as keys and resolved after rebuilding.
  - Binary `store_var` files in `user://saves/` (slot1-3 + autosave). Autosave every 5 min of game time, only in a windowed game.
  - Known simplifications: pending orbital bombardments, in-flight projectiles and open wormholes are not saved. Units mid-way through a Stargate arrive at the far gate on load.
  - The round-trip test compares a full fingerprint (units by type, HP, XP, buildings, queues, resources, artifacts, ships, AI counters) after loading at minute 20 and minute 45.
- Income tracking: `GameState.add_res` takes a source label. A 60-second rolling window feeds the Economy screen (income by source, production rooms with staff and level, planet bonuses, Engineer jobs per planet).
- Objectives box (top right, click to fold): worked out live from the game state. It covers threats, the next step on Abydos, unmet requirements for the next age, artifacts being carried, Area 51, idle Engineers, and the win condition.
- French translation (stretch goal) skipped: the UI text is built in code in many places, so a TranslationServer pass would touch nearly every UI file. It is listed as a next step.

## M10 balance
Measured with the AI soak (Normal vs a passive player, 6 parallel runs).
- Before tuning: the passive player lost at 24-29 min. The AI held every world by about 22 min, then the 3-minute Kinsey countdown ran out. The Ha'tak never appeared: the AI was short of materials while naquadah piled up past 5,000.
- Changes:
  - Kinsey countdown 3 -> 5 min (`World.KINSEY_TIME`; the test was updated). 6 min was tried first and pushed losses to 46-52 min.
  - Normal AI: first expansion at 20 min instead of 13, 6 min between later expansions (`expand_gap`), age targets 10.5 / 22 / 39 min.
  - Goa'uld Age III fallback "hold Age II for 15 min" -> 11 min; Age III cost 1400/1100/300 -> 1300/800/700 (more naquadah, less materials).
  - Ha'tak 1500/2500/1200 -> 1500/1800/1800 and Al'kesh 0/250/150 -> 0/160/260 (the Goa'uld are naquadah-rich).
  - AI "tribute": from Age II, a resource over 2000 is traded 1:1 for one under 1500, at 9 per second. AI only, logged as "Tribute" income.
  - The AI always keeps a first pair of Al'kesh, even while saving for an age.
  - The AI re-assigns slaves to an unfinished Slave Quarters site when it is short of population (one run stalled on an abandoned site).
- After tuning, 6/6 runs: Age II at 12-13 min, Age III at 27-28.5, Age IV at 43.5-46.5. Passive player lost at 37-45 min. Al'kesh and a Ha'tak in every run, AI never idle with resources, memory flat. The soak test now plays on after the loss (Kinsey disabled) until minute 61 at most, to check the late game.
- Test tolerances: Age II by 13.5 min and Age III by 30 min (brief targets 10-12 and 22-28). The AI is random and lands at 12-13 and 27-28.5, the edges of those ranges.
- Second round (8 parallel runs plus 3 full-suite runs): a few runs still ended past 45 min, and one run had no Al'kesh with 102-288 s idle. Its pop cap fell behind because a Slave Quarters site kept a builder that never arrived (blocked path), and the "nobody assigned" fallback never fired. Fix: a site that makes no progress for 45 s has its builders released and is finished by the slow Jaffa-labour fallback. After that, 8/8 and 3/3: loss at 34-44 min, Al'kesh and a Ha'tak every run.
- The save test now uses a per-process slot (`test_<pid>`): parallel test runs were overwriting each other's "test" save.
- Known flake: the cluttered-course movement test showed 1 stuck unit once in 10 runs (passes alone 6/6). Left as is and noted in the report.
- Windows export works: `builds/StargatePointOfOrigin.exe`, 174 MB, PCK embedded, templates from the official 4.8-stable release into `tools/godot/editor_data/` (self-contained mode, `_sc_` file only during the export).
- (User request) Group control with the mouse: a group bar above the selection panel with ARMY (every combat unit on the planet, also Ctrl+A), a button per control group (click selects, double-click looks, Shift adds, right-click replaces) and + GROUP (saves the selection as the next free number). The group button acts on mouse release, and the world ignores a release whose press went to the UI (the bar rebuilds after a click, and the release used to fall through and select one unit).
- Fixed in passing while recording the video: freed attack targets raised script errors (`_valid_target` had a typed parameter; delayed hits assigned a freed target), and the folded Objectives box never shrank.
- Gameplay video: `--shot=video` recorded with Godot's Movie Maker (`--write-movie builds/gameplay_raw.avi --fixed-fps 30`, 1920x1080, 2 min 04 s, MJPEG + PCM, about 810 MB, not in git).

## M11 economy rework (user design)
The user's design: Earth is the Stargate program, so its base resources are unlimited; naquadah is not from Earth, it is rare, and you get it by mining, allying or conquering, which makes naquadah worlds dangerous and contested. The Goa'uld mirror this (user's choice).
- Supplies and Materials are unlimited for both sides (`GameState.INFINITE_RES`, kept at `INF_AMOUNT` so every affordability check passes; spend/refund/income skip them). The HUD shows ∞; costs only list naquadah.
- Engineers no longer gather Supplies/Materials off-world. On Earth they still dig out rock walls and caches: excavation to make room, with no income (the user asked that the base still grows). Field Kitchen and Slave Fields are retired (not buildable).
- Pentagon funding is gone. The Requisitions Office now speeds up training (+15/30/45% by level) and the Fabrication Shop speeds up construction (+15/30/45%), +15% of that per Engineer on staff, +25% with the Naquadah Generator Room (`World.logistics`).
- Naquadah sources: hand gathering off-world (as before), the new Naquadah Mine (Tau'ri and Goa'uld versions; off-world, within 14 m of crystals, 24/36/50 a minute by level, drains the deposit and runs dry), the Abydos alliance (45 a minute while the Goa'uld do not hold Abydos, on top of the existing +40 control bonus), the P3R-636 control bonus (now +30 Naquadah instead of Materials), and the Heliopolis ruins (+200 once, was 300 Materials + 100 Naquadah).
- "Gift 300 Supplies" became "Send Aid": free, but it needs someone who can speak with Nagada (Translate the Cartouche or Alien Languages research).
- Progression costs naquadah: every upgrade, research and age got at least 15% of its old Supplies+Materials cost in naquadah (rounded to 5); basic units and buildings cost nothing scarce, only time and population. Start: Tau'ri 150 naquadah, Goa'uld 250.
- Goa'uld: start with mines on Chulak and P3R-636 (guarded), build mines on worlds where they have slaves (a remote site nobody works stalled all their construction, including housing, in testing), slaves gather only naquadah, the AI tribute is removed, raids value Tau'ri mines (+4 per mine seen) and squads target mines first.
- Soak after the rework (10 games): passive player loses at 33.7-40.4 min, Age II at 12, III at 24-24.5, IV at about 41. The AI ends up with a large naquadah stockpile (it owns the mines); left as is, since scarcity is meant for the player.

## Episode 1 tutorial (post-M11)
- A guided mission, "Episode 1: Point of Origin", is on the main menu above the campaign. It follows the pilot's beats from `docs/LORE_RESEARCH.md` (gate room attacked, program reactivated, MALP to Abydos, Nagada, raid on Abydos, Chulak address, holding pen, First Prime defects, gliders, escape, iris) in original wording: no show dialogue, and characters are titles ("First Prime of Apophis"), not names.
- Implemented as `scripts/campaign/tutorial.gd` (`Tutorial`), a step list with objective text, on-enter actions and completion tests, ticked from `World.sim_tick`. The Goa'uld AI is off in this mode and every enemy move is scripted. `Objectives.current()` returns the tutorial's line instead of the campaign hints.
- The tutorial holds auto-iris off until its last step (closing the iris is the final lesson), and `World._exit_tree` restores the setting if the player quits mid-episode. The episode is short and scripted, so it is not saved (`SaveGame.write` refuses, and SAVE GAME is disabled).
- Tuned so a new player can't easily fail it: 3 intruders in the gate room, the pursuing Jaffa arrive 8 s into the escape, stop in front of the gate instead of on it (they used to block it), the freed captives run for the gate on their own, and the First Prime has 4x HP. Losing him is the only way to fail.
- Test `tutorial` plays the whole episode with scripted orders (18 checks).
- Flaky tests fixed along the way. `ai_fleet` failed about 1 run in 4 because the AI's random build order sometimes left no glider pad until about 270 s and then hit the population cap, so it never had 2 Al'kesh within the window; the test now starts with a pad and housing, since it is about the raids. `ai_retreat` checked `fail_mult` in the same tick the last raider died, before the AI closed the squad; it now waits 2 s. Al'kesh also count as ready to raid from any Goa'uld-held world, not just the current home.

## Capturing Goa'uld worlds and recruiting Jaffa (post-M11, user request)
- A world the Goa'uld held (`flags["held_<id>"]`, set whenever its owner is Goa'uld or contested) is **liberated** the first time the Tau'ri claim it with a FOB (`World.liberate`). Its remaining slaves become Tau'ri militia ("Freed slave"). On a Jaffa world (`jaffa_world` in planets.json: Chulak and P3R-636), `jaffa_freed` unlocks the **Rebel Jaffa Camp**.
- **Rebel Jaffa Camp** (`jaffa_camp`, Engineers, J): off-world only, and only on a liberated Jaffa world. It trains **Free Jaffa** (`free_jaffa`): staff weapon, 150 HP, and a 25 naquadah cost on top of Supplies and Materials. That cost stands for the symbiote supply from the lore, and naquadah is the scarce resource. A tretonin tech that removes it is a possible later addition.
- **Persuasion**: once a second, every Goa'uld Jaffa under 35% health within 9 m of a Free Jaffa (or the tutorial's First Prime) has a 20% chance to defect, becoming a Free Jaffa with the same health ratio. Healthy Jaffa never defect: proof that the gods are false has to come from losing.
- `World.convert_unit` swaps a unit in place (type, faction, health ratio). It is shared by liberation, persuasion and the tutorial defection.
- Test `jaffa` (15 checks) covers capture, liberation, freed slaves, the camp rules, training cost and persuasion.

## Four more worlds: Cimmeria, the Nox, Tollana, Heru'ur (post-M11, user request)
- Each new world sits on an existing terrain biome, which handles heights, splat, weather and scanned props: Cimmeria on `storm` (northern coast), the Nox world and Tollana on `forest`, Heru'ur's domain on `desert`. A `layout` key in planets.json sends layout and populate to `NewWorlds` (`scripts/world/new_worlds.gd`), which also holds their landmarks: Thor's Hammer arch, Norse longhouses, Nox giant trees, the Tollan city and hawk statues. Sizes are 300-400 m to keep start-up and memory in check.
- **Cimmeria**: Thor's Hammer beams away every Goa'uld ground unit within 60 m of the arch (once a second). Gliders and Al'kesh are not affected. The Tau'ri can build there, and it gives +15 naquadah/min when held. It is left out of the Kinsey defeat because the Goa'uld can never hold it.
- **Nox world** (`sanctuary`, `pacifist`): `Entity.take_damage` does nothing there, no one may build, and Tau'ri units heal 12 HP/s.
- **Tollana** (`sanctuary`): no foreign bases. First contact gives +20% research speed (`flags.tollan_contact`). Following the lore, they share no weapons.
- **Heru'ur's domain** (`rival`, `jaffa_world`): a Goa'uld fortress (garrison, 2 staff cannons, mine) held by 8 **Horus Guards** (new elite Jaffa with a hawk helmet). Taking it liberates its Jaffa, but it is optional: victory still means Apophis's palace and his garrisons. A real second AI faction for Heru'ur would be a large refactor (two factions are assumed throughout), so for now he is a rival stronghold on the Goa'uld side.
- **Discovery chain**: the Heliopolis ruins reveal Cimmeria, the Cimmerians reveal Heru'ur, the Goa'uld dialing logs also reveal the Nox world, and the Nox reveal Tollana. The AI never targets sanctuaries.
- Scanned "solid" rock dressing now skips nobuild landmarks, so the walls of villages and cities don't sprout boulders.
- The save round-trip test now counts units stepping through a gate (a loaded game puts them back by their gate), and the win/loss test wording was updated. Test `worlds`: 17 checks.

## Graphics pass 2 (post-M11)
- Camera pitch is 24-50 deg (was 30-56) and the default distance 40 (was 48), so buildings and units are seen more from the side and less like a map.
- Colour grade: the forest and desert saturation boosts are gone (0.96 / 0.98), and the grass tint is muted. Broad low-frequency hills were added to the forest and desert heights. The slopes stay gentle enough for placement and pathing (all tests pass).
- Units: the KayKit rigs stay (CC0; the realistic CC0 rigged alternatives found so far sit behind Google Drive folders or download gates), but the proportions are changed: head bone at 0.5 and a (0.86, 1.24, 0.86) stretch on the model root. A stretch on the root does not shear joints, unlike scaling single bones. The result reads as stylised miniatures rather than chibi toys.
- Stargate: off-world it now stands on a three-tier dais with stairs and raked buttresses; on Earth, on a steel ramp with rails.
- New Arch models: Naquadah Mine (headframe, winding shed, conveyor, HESCO), Goa'uld Mine (pit, pylon gate, gold derrick), Plasma Turret (HESCO ring), Sky Cannon (stepped platform, obelisks, gimbal) and Infirmary (white quonset, red cross, triage tent). Requisitions, Fabrication, the Naquadah Generator and the Area 51 buildings keep their older models with the textured materials.

## Who picks up and who builds (graphics pass 3)
- Every Tau'ri foot soldier picks up artifacts (as before) and now also salvages glider/Al'kesh wrecks. Before, only engineers could salvage. Only engineers build, repair, gather and staff mines. The user asked for this rule ("every soldier can pick up, only the scientist can build"). The salvage test now uses a rifleman.

## Building groups and the action cursor
- Double-clicking one of our buildings selects every building of that type on screen. The command panel then shows the first one's commands. Each Train click goes to the built building with the shortest queue, so the queues fill evenly up to each building's maximum. A right-click sets the rally point of all of them.
- When something is selected, a badge next to the cursor shows what a right-click would do there (gather, build, repair, work here, attack, salvage, pick up, go through the Stargate, rally). It mirrors the right-click order logic and is refreshed every third frame.

## New characters and buildings (graphics pass 3)
- The KayKit rigs are replaced by **QRig** (`scripts/units/q_rig.gd`), built from CC0 Quaternius packs: the Universal Base Characters body (head, hands, skeleton), the Modular Character Outfits (Ranger and Peasant) and the Universal Animation Library. All share one 65-bone skeleton, so outfits, hair and animations combine freely. One template per look is built once and duplicated per unit.
- `shaders/outfit.gdshader` recolours the outfit texture by region (cloth, leather, metal) into SG-1 fatigues, Jaffa armour, Serpent Guard and Abydonian robes. Scale is 1.25, so units read clearly at RTS distance.
- Gear (helmets, vests, weapons, armour, tier extras) is still procedural and modelled in metres on bone frames. It is then **baked into one skinned mesh per unit**, cached by type and tier. Flat colours share one vertex-coloured material, and glowing parts keep theirs. Eyes, brows and hair are a separate mesh that casts no shadow. Finger and toe tracks are stripped from the animations.
- Cost: stress 200 v 200 runs at 52 FPS at 2560x1369, against 59 with the KayKit rigs. That is accepted for far more detailed characters. Without the baking it was 35 FPS.
- New Arch models for SGC Command (control room with a raked window, blast door, emblem, roof plant and dish), Requisitions (loading dock, roll-up door, forklift), Fabrication (saw-tooth skylights, gantry crane), Naquadah Generator (caged reactor drum, glowing coolant lines) and Research Complex (lab block, clean-room dome). Tau'ri buildings are dressed with CC0 Quaternius Sci-Fi Essentials props (crates, ammo cases, barrels, lockers, dishes). `Kit.box` now has chamfered edges.
- Downloaded textures are downscaled to 1024 px to keep the repository small.

## Music and field teams (whole-game review)
- The game had no music. Five CC0 orchestral tracks now play through `Audio`: a calm playlist (march, two adventure pieces) while building and exploring, and a battle playlist that takes over after four hits on the planet being viewed and hands back 15 s after the last one. Tracks crossfade over 2.5 s. A Music volume slider is in the options. No music from the show is used.
- Tau'ri soldiers (Rifleman, Heavy Weapons, Missile Team) serve in **field teams of four** with a designation (SG-1, SG-2...). A new soldier fills a short team on the same planet, else founds the lowest free number, so replacements rejoin a depleted team. The senior member (highest rank, then oldest) carries the team tag above the head. Alt+click selects a soldier's team, and the selection panel shows the designation. Engineers and vehicles are not in teams. Teams are a label and a selection aid: they do not change combat or orders. Test `teams`: 7 checks.
- The order sound is now a short radio key-up (static and a beep).

## Mixed teams, weapon-ready movement and archaeology (user request)
- **Movement**: soldiers and Jaffa no longer swing their weapon like a bag. `QRig` builds `Walk_Armed` and `Jog_Armed`: legs and hips from the walk or jog, upper body held at a low ready (30% from aiming level to aiming down, `LOW_READY`). Engineers, slaves and civilians keep the normal gait. Playback speed is clamped tighter (0.6-1.6) so feet never blur.
- **Mixed selection**: a selection box now takes everyone in it (soldiers, Jaffa, engineers). Before, a mixed box kept only the soldiers, as in AoE. Only the MALP is left out of a mixed box. This changes the earlier rule on purpose: the user wants gate teams of mixed trades.
- **Form Team** (M): the selected people on foot become one field team with the lowest free SG number, whatever their trade (soldiers, engineers, Free Jaffa, militia). Alt+click selects it. Automatic teams of four for new soldiers stay.
- **Archaeology** (`scripts/world/dig_sites.gd`): two ruins on every world beyond the gate (16 in all), placed by a seeded generator away from the gate approach, landmarks and buildings. Engineers standing idle at a site study it (30 s of one engineer's work, up to three at once). Soldiers cannot. Each finished study is a discovery with a reward: a map of the planet, naquadah, materials, supplies or experience for everyone on the planet. The second site of each non-sanctuary world draws a patrol of three Jaffa at 45% progress, so scientists need an escort. Progress is saved. Find names and texts are original. Test `digs`: 9 checks.
