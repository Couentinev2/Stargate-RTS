# Stargate-RTS

An open-source, unofficial fan-made real-time strategy game set in the Stargate SG-1 universe, built with Godot 4 and statically typed GDScript.

You run Stargate Command: gather resources under the mountain, dial other worlds, build forward bases, ally with Abydos and break the Goa'uld stronghold on Chulak before they break you.

![Main menu](qa/showcase/v1_01_main_menu.jpg)
![Open wormhole on Abydos](qa/showcase/v1_19_abydos_wormhole_open.jpg)
![Galaxy map](qa/showcase/v1_21_galaxy_map.jpg)

## Status

Playable v1 prototype (tag `v1-prototype`): five planets, three resources, ten unit types, a working Stargate (dialling, vortex, iris, one-way travel), fog of war, a Goa'uld AI with three difficulties, and a full menu-to-end-screen flow. Balance and audio are first passes. See [MORNING_REPORT.md](MORNING_REPORT.md) for the feature list and known issues.

## Run it

1. Download **Godot 4.8 stable** (standard build) from <https://godotengine.org/download> or the [GitHub releases](https://github.com/godotengine/godot/releases).
2. Either open `project.godot` in the editor and press F5, or unzip the Windows binary into `tools/godot/` and double-click `run_game.bat`.

The engine binary is not stored in this repository.

## Controls

| | |
|---|---|
| Pan / zoom / rotate | WASD or arrows or screen edge / mouse wheel / Q and E |
| Select | left-click, drag a box, Shift adds, double-click selects a type |
| Orders | right-click: move, attack, gather, build, enter an open gate |
| A / S / H | attack-move / stop / hold |
| B | build menu (Engineers) |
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
