extends Node
## Global signal hub.

signal alert(text: String, kind: String, zone_id: String, pos: Vector3)
signal subtitle(text: String, duration: float)
signal resources_changed(faction: String)
signal planet_discovered(planet_id: String, stage: int)
signal planet_owner_changed(planet_id: String)
signal gate_state_changed(zone_id: String)
signal game_over(victory: bool, reason: String)
signal selection_changed()
signal active_zone_changed(zone_id: String)
signal research_done(id: String)
signal sector_opened(id: String)
signal artifact_delivered(type: String, first: bool)
signal age_changed(faction: String, age: int)
signal unit_promoted(u: Node3D, rank: int)
signal ping(zone_id: String, pos: Vector3, color: Color)
