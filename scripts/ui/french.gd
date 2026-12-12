extends RefCounted
## The simulation returns status codes as English strings. Keep comparisons in
## game logic stable and translate only the value presented to the player.
const TERMS := {
	"Light":"légère","Medium":"moyenne","Heavy":"lourde","Air":"aérienne",
	"Supplies":"Vivres","Materials":"Matériaux","Naquadah":"Naquadah",
	"Gathered":"Récolte","Other":"Autres","Abydonian trade":"Commerce avec Abydos",
	"Cimmerian trade":"Commerce avec Cimméria","Freed slave":"Affranchi",
	"Archaeology":"Fouilles","Ship is full (20 pop)":"Vaisseau complet (20 places)",
	"Gather naquadah":"Extraire le naquadah","Gather materials":"Extraire les matériaux",
	"Gather supplies":"Récolter les vivres","Salvaged: Death Glider Wreckage":"Débris de planeur récupérés",
	"Address already known":"Adresse déjà connue",
	"Already advancing":"Passage d’âge en cours","Already at the highest level":"Niveau maximal atteint",
	"Already developed":"Déjà développé","Already in hyperspace":"Déjà en hyperespace",
	"Already in orbit there":"Déjà en orbite à destination","Already open":"Déjà ouvert",
	"Already researched":"Recherche déjà terminée","Already upgrading":"Amélioration en cours",
	"Road":"Laissez la route libre","Blocked":"Site encombré","Can only be built at Area 51":"Zone 51 uniquement",
	"Can only be built offworld":"Hors de la Terre uniquement","Can only be built on Earth":"Sur Terre uniquement",
	"Cannot be built inside the mountain":"Impossible sous la montagne",
	"Final age reached":"Dernier âge atteint","Ground too uneven":"Terrain trop accidenté",
	"In progress":"En cours","Its people will not allow any base here":"Les habitants refusent toute base.",
	"No gliders ready":"Aucun planeur disponible","No infantry inside the ring circle":"Aucun fantassin dans les anneaux",
	"No such world":"Planète inconnue","No troops aboard":"Aucune troupe à bord",
	"No X-302s aboard":"Aucun X-302 à bord","No X-302s here to dock":"Aucun X-302 à embarquer",
	"Not enough resources":"Ressources insuffisantes","Not in orbit":"Hors orbite",
	"Nothing below":"Aucune surface accessible","Nothing selected":"Aucune sélection",
	"One project at a time":"Un seul projet à la fois","Only on a liberated Jaffa world":"Sur un monde jaffa libéré",
	"Only one command post per planet":"Un poste de commandement existe déjà",
	"Out of bounds":"Hors de la zone de construction","Queue is full":"File d’attente pleine",
	"Sector sealed":"Secteur verrouillé","Still under construction":"Construction en cours",
	"Unexplored":"Zone à explorer","We have no coordinates for that world":"Coordonnées de cette planète inconnues",
	"Sector B":"Secteur B","Sector C":"Secteur C","Sector D":"Secteur D",
	"Storage level east of the gate room: new floor space and fresh rock to mine.":"Stockage et roche à extraire à l’est de la salle de la Porte.",
	"Deep west level: room for the infirmary and more workshops, with richer rock.":"À l’ouest, de la place pour l’infirmerie et les ateliers.",
	"The lowest level, sealed since the base was built. Largest floor and the richest rock.":"Le niveau le plus profond offre le plus vaste espace à aménager."
}

static func term(s: String) -> String:
	return TERMS.get(s,s)

static func message(s: String) -> String:
	if TERMS.has(s):
		return TERMS[s]
	if s.begins_with("Requires Age "):
		return "Âge %s requis" % s.trim_prefix("Requires Age ")
	if s.begins_with("Requires "):
		return "Prérequis · " + s.trim_prefix("Requires ")
	if s.begins_with("Limit reached "):
		return s.replace("Limit reached","Limite atteinte")
	if s.begins_with("Hangar bay full "):
		return s.replace("Hangar bay full","Hangar complet")
	if s.begins_with("Not enough resources "):
		return s.replace("Not enough resources","Ressources insuffisantes")
	if s.begins_with("Level "):
		return s.replace("Level ","Niveau ")
	if s.begins_with("Must be within "):
		return "Construisez à moins de %s m de la Porte." % s.get_slice(" ",3)
	if s.begins_with("Must be built next to "):
		return "Rapprochez-vous des cristaux de naquadah."
	if s.begins_with("Rings cycling "):
		return s.replace("Rings cycling","Anneaux en recharge")
	if s.begins_with("Weapons recharging "):
		return s.replace("Weapons recharging","Recharge en cours")
	if s.begins_with("Opening the blast door to "):
		return "Ouverture du secteur %s…" % s.trim_suffix("...").right(1)
	if s.ends_with(" is open. New floor space and rock walls available."):
		return "Secteur %s ouvert. Vous pouvez creuser et agrandir la base." % s.get_slice(" ",1)
	if s.ends_with(" complete"):
		return s.trim_suffix(" complete")+" · Construction terminée"
	if s.contains(" upgraded to level "):
		return s.replace(" upgraded to level "," · Niveau ")
	if s.ends_with(" has run dry. Build a new one by another deposit."):
		return "Filon épuisé sur %s. Installez une nouvelle mine près d’un autre gisement." % s.get_slice(" has run dry.",0).get_slice(" on ",1)
	if s.ends_with(" picked up. Bring it through the gate to the Research Lab."):
		return s.get_slice(" picked up.",0)+" · Rapportez cet artefact au laboratoire du SGC."
	if s.ends_with(" dropped!"):
		return s.trim_suffix(" dropped!")+" · Artefact au sol"
	if s.begins_with("No Research Lab on Earth"):
		return "Construisez un laboratoire au SGC pour recevoir l’artefact."
	if s.ends_with(" is fully staffed"):
		return s.trim_suffix(" is fully staffed")+" · Effectif complet"
	if s.ends_with(" cannot fit through the Stargate. It travels aboard the Prometheus."):
		return "Un chasseur ne passe pas par la Porte. Embarquez-le sur le Prométhée."
	return s
