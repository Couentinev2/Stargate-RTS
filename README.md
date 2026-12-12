# Stargate-RTS

An open-source, unofficial fan-made real-time strategy game set in the Stargate SG-1 universe, built with Godot 4 and statically typed GDScript.

You run Stargate Command: gather resources under the mountain, dial other worlds, build forward bases, ally with Abydos and break the Goa'uld stronghold on Chulak before they break you.

**Gameplay video (2 min 17 s):** [docs/media/gameplay.mp4](docs/media/gameplay.mp4): building the SGC, the four ages, dialing the gate, a forward base on Abydos, battles, ships in orbit, a Rebel Jaffa camp, and the new worlds (Thor's Hammer on Cimmeria, the Nox, Tollana, Heru'ur's fortress).

![SGC at Age IV](qa/showcase/03_sgc_age4.jpg)
![Battle on Abydos](qa/showcase/09_battle_abydos.jpg)
![Ha'tak over Chulak](qa/showcase/12_hatak_over_chulak.jpg)

## Status

Phase 2 (tag `phase2-m10`): four ages per faction, artifacts and an Archive, Tier II/III unit lines with veterancy, a 200 m SGC with sectors, 400-500 m planets, Area 51, X-302s, Al'kesh, the Prometheus and Ha'taks in orbit, weather, save/load, game speed, a tech tree and an economy screen. See [PHASE2_REPORT.md](PHASE2_REPORT.md) for what's new, measurements and known issues. The v1 prototype is tagged `v1-prototype` ([MORNING_REPORT.md](MORNING_REPORT.md)).

## New to the game?

Pick **EPISODE 1: POINT OF ORIGIN** on the main menu. It's a guided first mission loosely following the show's pilot. The gate room comes under attack, you reactivate the program, probe Abydos with a MALP, find the raiders' address and free the captives on Chulak, where the First Prime of Apophis changes sides. One step at a time, it teaches the camera, selection, combat, training, gate travel, building, anti-air and the iris.

## Economy

Supplies and Materials are unlimited (∞): Earth's industry backs the Stargate program. Naquadah is the scarce resource, and Earth has none. Mine it off-world (mines run dry, and the Goa'uld come for them), trade for it by allying with the Abydonians, or take the Goa'uld mines. Ages, techs, unit lines and ships cost naquadah.

## Run it

1. Download **Godot 4.8 stable** (standard build) from <https://godotengine.org/download> or the [GitHub releases](https://github.com/godotengine/godot/releases).
2. Either open `project.godot` in the editor and press F5, or unzip the Windows binary into `tools/godot/` and double-click `run_game.bat`.

The engine binary is not stored in this repository.

## Controls

| | |
|---|---|
| Pan / zoom / rotate | WASD or arrows or screen edge / mouse wheel / Q and E |
| Select | left-click, drag a box, Shift adds, double-click selects a type |
| Groups | ARMY button or Ctrl+A: every combat unit on the planet. + GROUP button or Ctrl+1-9 saves the selection; click the group number (or press 1-9) to select it, double-click to look at it, right-click to replace it |
| Orders | right-click: move, attack, gather, build, enter an open gate |
| A / S / H | attack-move / stop / hold |
| B | build menu (Engineers); K in it builds a Naquadah Mine next to crystals off-world |
| G | send the selection through the Stargate |
| F1-F5, Tab | jump to a planet, galaxy map |
| V | send a MALP (Stargate selected) |
| F6 / F7 / F8 | Archive / Tech tree / Economy overview |
| P, + / - | pause, game speed (x0.5, x1, x1.5, x2) |
| Esc | cancel, deselect, pause menu (save and load are there: 3 slots plus an autosave every 5 min) |

## Contributing

Issues and pull requests are welcome.

- Everything (worlds, units, buildings, UI) is built in code; start with [docs/DESIGN.md](docs/DESIGN.md) and [docs/DECISIONS.md](docs/DECISIONS.md).
- Balance numbers live in `data/*.json`.
- Before opening a PR, run the test suite and keep it green:
  `godot --headless --path . res://tests/run_tests.tscn` (add `-- --quick` to skip the long soak test).
- **Assets must be CC0, OFL or similarly permissive, and listed in [CREDITS.md](CREDITS.md).** Do not add anything ripped from the show or from other games: no footage, audio, logos, actor likenesses or quoted dialogue.

## Licence and legal

- Code: [MIT](LICENSE).
- Third-party textures, fonts and icons keep their own licences (CC0, OFL, CC BY 3.0); see [CREDITS.md](CREDITS.md).
- Stargate, Stargate SG-1 and all related names and concepts are trademarks and copyrights of their respective owners (MGM / Amazon). This is a non-commercial fan project, not affiliated with or endorsed by them. The MIT licence covers this project's original code only and grants no rights to the Stargate franchise.
