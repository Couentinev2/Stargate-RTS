# Design overview

A single-player 3D RTS prototype. You run Stargate Command, dial other worlds, gather three resources, build forward bases and break the Goa'uld stronghold on Chulak. Balance numbers live in `data/*.json`; this file describes how the pieces fit.

## Core loop
1. Earth: Engineers mine rock walls (Materials) and caches (Supplies); a funding trickle adds Supplies.
2. Dial Abydos (known from the start). Scout with a MALP, send a team, build a Forward Operating Base near the gate.
3. Gather Naquadah off-world; build Barracks, Armory, Research Lab; ally with Abydos.
4. Discover Chulak (trace an enemy wormhole, or research), Tollan (reach the Abydos cartouche) and Heliopolis (research after the cartouche).
5. Assault Chulak through the gate and destroy the Palace and every garrison.

## Planets (`data/planets.json`, `scripts/world/zone_gen.gd`)
| Planet | Size | Biome | Start | Notes |
|---|---|---|---|---|
| Earth | 120 m | underground base | Tau'ri | no Naquadah, walls are Materials |
| Abydos | 300 m | desert | Neutral, address known | pyramid, Nagada, cartouche, rich Naquadah |
| Chulak | 300 m | forest | Goa'uld, unknown | palace, developed base, AI home |
| Tollan | 220 m | volcanic | Goa'uld outpost, unknown | lava channels, garrison |
| Heliopolis | 220 m | storm coast | unclaimed, unknown | ruins bonus +300 Materials +100 Naquadah |

## Economy
Supplies, Materials, Naquadah. Workers carry 10 and return to the nearest drop-off. Field Kitchen / Slave Fields are infinite slow Supplies nodes worked by one worker. Each controlled off-world planet adds Supplies per minute. Population cap 200; command buildings and housing raise it.

## Units and buildings
Eight combat/worker units (Engineer, Rifleman, Heavy Weapons, Missile Team; Slave, Jaffa, Serpent Guard, Death Glider) plus MALP and Abydonian militia. Armor classes light / medium / heavy / air / building with per-weapon multipliers in `data/units.json`. Buildings and their trainables, upgrades and turret stats are in `data/buildings.json`.

## Stargate (`scripts/world/stargate.gd`)
States: idle, dialling (ring spins, seven chevrons lock with callouts), vortex (kills anything in the marked zone), open-outgoing, open-incoming, closing. One-way travel. Two ways to use it: dial from the gate then right-click the event horizon, or select units and press G / right-click the gate and pick a destination (they wait clear of the vortex and file through). Busy gates queue requests. Earth's iris destroys hostile arrivals when closed.

## Discovery and control
Stages per planet: Unknown, Address known, Scouted (MALP), Explored (units). Ownership: none, neutral, Tau'ri, Goa'uld, contested, allied; decided by command buildings.

## AI (`scripts/ai/`)
- **Strategic** (every few seconds): slave economy balancing, housing before cap, build order, rebuilds, upgrades, production weighted by what it has seen of your army, scouting, target scoring, harassment raids, massed assaults that escalate, expansion to unclaimed worlds, probing Earth.
- **Tactical** (per squad): muster by the home gate, travel together, pick objectives (workers for raids, command posts for assaults, avoid MG nests without force), Serpent Guards lead, rest wounded Jaffa, retreat through the gate when outmatched, remember failures.
- **Home defence**: local defenders respond to threats; a serious attack on the home world recalls every expedition.
- **Micro** (in `unit.gd`): auto-acquire, focus fire on Normal+, leash, glider strafing.
- F9 shows the AI's goal, resources, army, knowledge and squads.

## UI (`scripts/ui/`)
Top bar (resources, population, planet, gate status, research, clock), minimap with fog and pings, selection panel, 3x5 command card with hotkeys/tooltips/costs, clickable alerts, subtitles, dial dialog with glyph pad, galaxy map, pause/settings/help, end screen with stats, main menu, loading tip and briefing.

## Win / loss
Win: no Goa'uld command building remains. Loss: SGC Command destroyed, or the Goa'uld hold all four off-world planets for three minutes.
