# Stargate-RTS

An open-source, unofficial fan-made real-time strategy game set in the Stargate SG-1 universe, built with Godot 4 and statically typed GDScript.

You run Stargate Command: gather resources under the mountain, dial other worlds, build forward bases, ally with Abydos and break the Goa'uld stronghold on Chulak before they break you.

## Mise à jour Expédition

**Français** et **English** sont disponibles en haut à droite de l’accueil. En partie, ouvrez **Menu → Paramètres → Langue**. Le choix s’applique sans redémarrer et reste enregistré pour les prochaines sessions. Les noms internes des unités et des planètes restent identiques dans les sauvegardes. Consultez le [guide du premier départ](docs/Guide-Galaxie-vivante.txt) pour préparer votre première expédition.

**English** — Choose **English** in the upper right corner of the title screen or use **Menu → Settings → Language** during play. The game remembers your choice. Open `project.godot` in Godot 4.8 and press F5, or run `builds/Stargate-Expedition.exe` if you have a Windows build. See the [quick start guide](docs/Expedition-Quick-Start-EN.txt) for your first mission.

![L’accueil bilingue, la construction au SGC et une mission de Valmont](qa/showcase/languages.jpg)

### Bande-annonce RTS

Deux montages locaux de 60 secondes en 1080p à 24 images/s accompagnent cette version. Ouvrez `builds/Stargate-RTS-FR.mp4` ou `builds/Stargate-RTS-EN.mp4`. Des captures d’interface et des plans mis en scène dans Godot racontent l’incursion, les premiers contacts, le convoi de Chulak et l’appel de Cimméria. Les transmissions sont écrites à l’écran. La musique *Chest of Adventure* d’Eldritch Grim (CC0) et les effets sonores viennent du projet.

Pour refaire les captures et les deux montages sous Windows, installez localement `tools/godot/Godot_v4.8-stable_win64_console.exe` et `tools/ffmpeg/ffmpeg.exe`. Ouvrez d’abord le projet dans Godot pour importer les ressources, puis lancez `./tests/rts_trailer.ps1 -Capture` sous PowerShell 7 depuis la racine du dépôt. Sans `-Capture`, le script réutilise les images locales. La scène `tests/languages.tscn` vérifie les catalogues et, avec le rendu actif, teste les deux sélecteurs et le maintien de l’équipe en jeu.

### Première expédition

Ouvrez `project.godot` avec Godot 4.8 et appuyez sur **F5**. Sous Windows, vous pouvez aussi double-cliquer sur `builds/Stargate-Expedition.exe` si l’export est présent dans votre dossier. Il contient Godot et les ressources du jeu.

- **Lancer l’expédition** commence à l’âge I au SGC, lors d’une activation imprévue. Après le prologue, les bases, les armées et les flottes évoluent en parallèle dans la même galaxie.
- **Tab** ouvre l’Atlas. Sélectionnez un monde pour lire son dossier, envoyer une sonde, repérer un lieu ou ordonner un saut à un vaisseau capital.
- Les pistes se débloquent avec les découvertes. Étudiez le cartouche d’Abydos, rencontrez la résistance sur Chulak ou cherchez les inscriptions des Quatre sur Heliopolis.
- Le plateau d’Abydos accueille la première base entre les chemins des ruines et de Nagada. Sur Chulak, le sentier ouest permet d’approcher la résistance en laissant l’avenue fortifiée au nord.
- Négociez avec **Cimmeria** pour obtenir du naquadah, avec **les Nox** pour soigner vos troupes près des bases avancées, et avec **Tollana** pour accélérer la recherche. L’alliance avec Nagada reste disponible sur Abydos.
- Une flotte hostile seule en orbite suspend les revenus planétaires en naquadah de la faction qu’elle bloque. Les mines et la construction au sol continuent de fonctionner.
- Pour gagner, tenez trois mondes hors Terre, dont un libéré des Goa’uld, et gardez un accord actif pendant 90 secondes.
- Sélectionnez un ingénieur et appuyez sur **B** pour construire. Le tracé au sol indique l’emprise du bâtiment, la raison d’un refus de placement et, pour un avant-poste, la portée de la Porte.
- Le bouton **Âge** présente les conditions et lance l’avancée au SGC quand elles sont remplies. Les flèches du panneau de construction permettent d’accéder aux bâtiments des âges suivants.

**Gameplay video:** recorded locally with `--shot=video` (writes `docs/media/gameplay.mp4`, not stored in the repository because of its size). It shows building the SGC, the four ages, dialing the gate, a forward base on Abydos, battles, ships in orbit, a Rebel Jaffa camp and the new worlds.

## L’incursion et les missions de Valmont

![Sékhem, SG-1, les missions de Valmont et la route du naquadah sur Chulak](qa/showcase/operations.jpg)

Une **nouvelle expédition** débute par l’arrivée de Sékhem. Son bouclier est impénétrable. Battez ses trois Jaffas pour le faire fuir par la Porte. La générale annonce la réactivation du programme et présente les quatre membres de SG-1. **Espace** ou **Échap** passe la séquence. Les sauvegardes ayant terminé le prologue reprennent directement la partie.

Ouvrez **Missions** au-dessus des portraits ou avec **O** en vue tactique. Les contrats sont facultatifs. **Localiser** affiche la zone de l’objectif et **P** suspend le temps de jeu. Accepter une mission ne déplace aucune troupe.

- **Les voix du sable** rapporte 40 naquadah pour la première fouille sur Abydos si vous acceptez la mission avant de l’achever.
- **Passage discret** est disponible au SGC avec **G** pour un à quatre membres à pied sans artefact. Choisissez un monde hostile déjà reconnu par un MALP. Chaque membre est camouflé pendant 22 s à son arrivée. Il peut marcher ou attendre. Un combat, une compétence ou un travail dissipe le camouflage. Recharge de 80 s.
- **La route du naquadah** apparaît sur Chulak, Tollan et le monde d’Heru’ur. Suivez le repère rouge, puis clic droit sur la barge visible ou **U**. Éliminez son escorte et tenez 6 s dans un rayon de 10 m pour saisir 75 naquadah. La première prise sous contrat rapporte 25 de plus par monde. Les soldats hors SG-1 présents à la saisie gagnent 40 XP. Les caravanes civiles restent distinctes.
- **Veine noire** offre 90 naquadah pour détruire la mine désignée. Cette destruction coupe la route même sans contrat. Pour toucher les deux primes, interceptez d’abord le fret.
- **Appels alliés** sur Abydos, Cimméria, Édora et Langara. À l’acceptation, vous disposez de 90 s sur Abydos et 65 s ailleurs avant l’assaut. Tenez 90 s ou repoussez les Jaffas. Une occupation sans opposition de 15 s fait tomber le village. Victoire, 90 naquadah et 40 XP aux défenseurs proches. En cas de défaite, la reconstruction coûte au plus 25 naquadah et l’alliance subsiste. Classez le rapport pour rétablir les appels après 7 min.

## Équipe SG-1

![Les quatre spécialistes et la générale Valmont devant la Porte, scène composée dans Godot](qa/showcase/orion.jpg)

Après l’incursion, le SGC détache quatre spécialistes. Dans une sauvegarde d’expédition déjà avancée, ils arrivent à la reprise de la simulation. **F9** retrouve les membres présents sur le même monde. Un clic sur un portrait centre la vue sur cette personne, et **Maj + clic** ajoute un membre à la sélection locale. **G** ouvre les destinations. Leurs quatre places réservées préservent la capacité de recrutement de votre base.

| Personnage original | Action |
| --- | --- |
| Capitaine Maëlle Vasseur | **J** accélère de 35 % la marche des troupes à pied dans un rayon de 18 m pendant 12 s. |
| Dr Sami Nadir | **I** repère des vestiges sur une autre planète. **Y** envoie le groupe vers la fouille repérée la plus proche. |
| Dr Inès Kouri | Soigne automatiquement une personne proche hors combat. **K** rend 40 PV aux blessés dans un rayon de 14 m. |
| Lieutenant Elias Park | **L** surveille un rayon de 65 m pendant 12 s. |
| Générale Ariane Valmont | Cliquez sur sa fiche pour accélérer les chantiers et réparations ou la formation locale de 50 % pendant 40 s. L’évacuation réduit de 40 s le temps de convalescence des blessés de SG-1. Un ordre toutes les 100 s. |

Chaque spécialiste revient au SGC avec son expérience. Son délai individuel passe de 75 à 105, puis 135 et enfin 165 s au maximum. Une infirmerie terminée le réduit de 30 s. Les portraits affichent le décompte et l’infobulle indique le délai de la prochaine perte. Dans une ancienne sauvegarde sans compteur, un dossier de vétéran atteste d’au moins une évacuation et compte pour une perte. La générale reste en poste au niveau 27, accessible en visite. Pour afficher le diagnostic de performance, utilisez **Maj + F9**.

### Fouilles et ordres

- **F6 → Fouilles** permet de retrouver les sites repérés, de suivre les relevés et de consulter les trouvailles. Un clic droit sur les vestiges commence une fouille à l’arrivée. Seuls, Nadir, un archéologue du laboratoire et un ingénieur terminent respectivement en 10, 15 et 30 s. Jusqu’à trois chercheurs peuvent coopérer. Une traduction par les spécialistes d’au moins un tiers du relevé rapporte 25 naquadah supplémentaires.
- **R** puis clic sur le terrain ou la minicarte définit une patrouille aller-retour. **S** l’arrête. **Maj + clic droit** enchaîne les ordres. Le tracé montre le chemin de la première unité sélectionnée et les destinations suivantes.
- Dans une file de production, le clic gauche donne la priorité à une tâche en préservant le travail en cours. Le clic droit annule une tâche et rembourse son coût. Sélectionnez plusieurs bâtiments du même type pour comparer les files. Le clic droit sur la carte de terrain fixe le point de ralliement des recrues.

### Contrôles de la campagne

- `godot --headless --path . res://tests/orion_journey.tscn -- --ai` simule l’incursion, le premier contrat de fouilles et le retour de SG-1 par la Porte. Ajoutez `--hard` après `--ai` pour tester la difficulté élevée.
- `godot --headless --path . res://tests/operations.tscn` couvre les primes, les annulations et la reprise de missions sauvegardées. Les scènes `tests/incursion.tscn`, `tests/phase_transit.tscn`, `tests/freight.tscn`, `tests/allied_distress.tscn` et `tests/orion_play.tscn` isolent chaque mécanique.
- `godot --path . --windowed --resolution 1600x900 --fixed-fps 30 res://tests/operations_ui.tscn` contrôle les commandes, les transitions et les écrans avec le rendu 3D actif. La scène `tests/orion_portraits.tscn` génère les vignettes à partir des modèles du jeu.

La capture locale de 41 secondes `builds/Stargate-Expedition-Prologue.mp4` montre le début d’une nouvelle expédition à vitesse normale, avec l’interface et le son du jeu.

## Visite du SGC

Démarrez une nouvelle expédition pour retrouver le plan sur deux niveaux. Les anciennes sauvegardes conservent leur base, leurs constructions et leurs galeries.

Sur Terre, cliquez sur **Visiter le SGC** au-dessus de la minicarte ou appuyez sur **F11**. La visite suspend la simulation. **ZQSD** ou **WASD** pour marcher, **Maj** pour accélérer, clic maintenu pour regarder. Les boutons du bas vous amènent directement dans une pièce.

- Au **niveau 28**, la rampe fait face au poste de commandement. Les passages latéraux mènent au laboratoire, à la salle d’observation et aux ascenseurs.
- Au **niveau 27**, la salle de briefing et le bureau du général sont réservés à la visite. Regardez vers la Porte depuis la baie vitrée.
- **Tab** ou les boutons en haut changent d’étage où que vous soyez. Près de l’escalier ou de l’ascenseur, **E** mène au palier correspondant. **Échap** ou **F11** rétablit la vue tactique.

Pour vos premières constructions, **F12** cadre l’aile nord du niveau 28 et ouvre le menu de construction si un ingénieur est disponible. Répartissez vos bâtiments dans les six parcelles libres. Deux couloirs rejoignent la salle de la Porte. **F12** y ramène la caméra. Les parties qui possèdent déjà le SGC sur deux niveaux bénéficient également de cette aile.

Pour agrandir la base, sélectionnez le poste de commandement en vue tactique. Les secteurs B, C et D se débloquent aux âges I, II et III. Cliquez sur l’alerte d’ouverture pour voir la bâche se retirer. L’espace libéré devient constructible et accessible à pied. Le laboratoire de recherche qui traite les artefacts reste à construire.

Le plan s’inspire du schéma fourni et de la [fiche du SGC sur Stargate Fusion](https://www.stargate-fusion.com/fiches/2487-stargate-command-sgc.html). La vidéo `builds/Stargate-Visite-SGC.mp4` est une capture mise en scène avec `tests/sgc_tour.tscn` à 24 images par seconde.

## De l’autre côté de la Porte

Sur Abydos, suivez la piste de Nagada pour arriver au marché. Sur Chulak, prenez le sentier ouest jusqu’aux maisons de la résistance. Chez les Nox, restez près du lac quelques instants et levez les yeux.

Les onze mondes hors Terre ont chacun leur lumière, leurs sols, une architecture locale et une ambiance sonore. Sur Abydos, Chulak, Cimméria, Édora, Langara et Tollana, cliquez sur **Parler** ou sur un habitant visible. Le MALP permet un premier échange radio. Les habitants réagissent ensuite à l’arrivée de votre équipe. Choisissez une destination pour la marquer sur le terrain et la minicarte. Les unités restent sous vos ordres et le brouillard de guerre reste actif.

Les trois nouvelles escales s’inspirent des fiches de Stargate Fusion. Leurs quêtes et dialogues ont été écrits pour la campagne.

- Après une reconnaissance d’Abydos, rendez-vous sur [Édora](https://www.stargate-fusion.com/fiches/encyclopedie/13-planetes/2664-edora-p5c-768.html). Les deux pistes suivantes peuvent être suivies dans l’ordre de votre choix.
- À l’est, inspectez la météorite pour découvrir [Kheb](https://www.stargate-fusion.com/fiches/encyclopedie/13-planetes/2715-kheb-p9c-292.html). Une équipe à pied peut y suivre la lanterne jusqu’au temple pour cartographier la vallée.
- À l’ouest, rencontrez les fermiers et concluez un accord dans l’Atlas pour accéder à [Langara](https://www.stargate-fusion.com/fiches/encyclopedie/13-planetes/2666-langara-p2s-4c3.html). Envoyez un ingénieur à la centrale pour remettre le tramway en service. La délégation vous attend à la gare.

Les routes de la campagne restent libres lors du placement d’un bâtiment. Les avant-postes sont à construire à portée de la Porte. Les Nox et les Tollans de Tollana interdisent toujours les bases étrangères.

![Le SGC, son aile nord et les nouveaux contacts](qa/showcase/expedition_nord.jpg)

Le montage précédent reste disponible dans `builds/Stargate-Expedition-Trailer.mp4`. Elle mêle vues tactiques et scènes mises en place dans Godot. Pour la reproduire depuis la racine du projet, lancez `godot --path . --windowed --resolution 1600x900 --fixed-fps 24 --audio-driver Dummy res://tests/expedition_trailer.tscn -- --film` puis `./tests/render_trailer.ps1` sous PowerShell avec FFmpeg. La musique est *Chest of Adventure* d’Eldritch Grim (CC0).

Rapprochez la caméra à la molette pour regarder à hauteur de la Porte. Les dernières étapes du zoom abaissent le point de vue. Reculez pour retrouver la vue tactique et les pistes qui mènent aux sites à explorer.

![Arrivée d’une équipe sur Abydos avec les commandes de jeu](qa/showcase/voyage_abydos.jpg)

La visite de 42 secondes se trouve dans `builds/Stargate-Voyage.mp4` sur la machine de développement. Elle montre les décors du jeu en caméra libre, avec le terrain révélé et sans l’interface. La musique est *Chest of Adventure* d’Eldritch Grim, déjà incluse dans le jeu. La scène de contrôle `tests/planet_art.tscn` parcourt les onze mondes avec le moteur de rendu actif. L’option `--fixed-fps 24` et l’argument utilisateur `--film` permettent d’enregistrer la séquence image par image dans `qa/screenshots/voyage_frames`.

![Les huit mondes vus dans le moteur du jeu](qa/showcase/voyage.jpg)

## Niveau 28

Les modèles sont générés en 3D dans Godot. Les anciennes parties utilisent les nouvelles silhouettes dès le chargement. La molette rapproche la caméra, **Q** et **E** permettent de regarder le SGC sous un autre angle.

![Vue de jeu au départ de l’expédition](qa/showcase/expedition_jeu.jpg)

Les gros plans ci-dessous montrent les modèles du jeu mis en scène dans leur environnement, avec l’interface masquée.

[La Porte](qa/showcase/expedition_porte.jpg) · [Salle de contrôle](qa/showcase/expedition_controle.jpg) · [Équipe du SGC et MALP](qa/showcase/expedition_sgc.jpg) · [Jaffas](qa/showcase/expedition_jaffas.jpg) · [Base avancée](qa/showcase/expedition_base.jpg) · [Palais](qa/showcase/expedition_palais.jpg) · [Appareils](qa/showcase/expedition_appareils.jpg)

Les vérifications des modèles, des améliorations et des composants animés se lancent avec `godot --headless --path . res://tests/visual_models.tscn`.

## Status

Phase 2 (tag `phase2-m10`): four ages per faction, artifacts and an Archive, Tier II/III unit lines with veterancy, a 200 m SGC with sectors, 400-500 m planets, Area 51, X-302s, Al'kesh, the Prometheus and Ha'taks in orbit, weather, save/load, game speed, a tech tree and an economy screen. See [PHASE2_REPORT.md](PHASE2_REPORT.md) for what's new, measurements and known issues. The v1 prototype is tagged `v1-prototype` ([MORNING_REPORT.md](MORNING_REPORT.md)).

## New to the game?

Lancez l’expédition et suivez les objectifs en haut à droite. Glissez pour sélectionner vos troupes et donnez vos ordres au clic droit. Après l’alerte au SGC, envoyez une sonde à Abydos, puis des ingénieurs pour établir votre première base hors-monde.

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
