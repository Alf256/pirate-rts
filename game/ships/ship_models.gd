class_name ShipModels
extends RefCounted
## Modèle de chaque navire, selon son type et sa classe. Un seul dessin par navire : sa
## coque, ses voiles et ses pavillons prennent les couleurs du camp qui le mène, même
## capturé. Fabriqués par `tools/models/ships.js`.

enum Look { FRIGATE, GALLEON, BRIG, SHIP_OF_THE_LINE, WHALER, SCHOONER, PATACHE, XEBEC, AVISO, FISHING_BOAT, PIRAGUA, OUTRIGGER, FISHING_CANOE, GREAT_PIROGUE }

const SCENES: Dictionary[int, PackedScene] = {
	Look.FRIGATE: preload("res://assets/models/ship_frigate.glb"),
	Look.GALLEON: preload("res://assets/models/ship_galleon.glb"),
	Look.BRIG: preload("res://assets/models/ship_brig.glb"),
	Look.SHIP_OF_THE_LINE: preload("res://assets/models/ship_of_the_line.glb"),
	Look.WHALER: preload("res://assets/models/ship_whaler.glb"),
	Look.SCHOONER: preload("res://assets/models/ship_schooner.glb"),
	Look.PATACHE: preload("res://assets/models/ship_patache.glb"),
	Look.XEBEC: preload("res://assets/models/ship_xebec.glb"),
	Look.AVISO: preload("res://assets/models/ship_aviso.glb"),
	Look.FISHING_BOAT: preload("res://assets/models/fishing_boat.glb"),
	Look.PIRAGUA: preload("res://assets/models/fishing_boat_pirate.glb"),
	Look.OUTRIGGER: preload("res://assets/models/islander_outrigger.glb"),
	Look.FISHING_CANOE: preload("res://assets/models/islander_fishing_canoe.glb"),
	Look.GREAT_PIROGUE: preload("res://assets/models/islander_great_pirogue.glb"),
}
## Pirogues des Indigènes (`tools/models/islanders.py`) : leurs gens et leur voile sont dans le
## modèle, sans pont, canon, ancre ni toile à teindre.
const CANOES: Array[Look] = [Look.OUTRIGGER, Look.FISHING_CANOE, Look.GREAT_PIROGUE]
## Leurs modèles n'ont pas la longueur commune des autres navires : ceci la leur donne.
const CANOE_SIZES: Dictionary[int, float] = {
	Look.OUTRIGGER: 1.25, Look.FISHING_CANOE: 1.43, Look.GREAT_PIROGUE: 0.88,
}
## Cales des petits navires, les seuls qu'un port construit.
const SLIPS: Dictionary[int, PackedScene] = {
	Look.SCHOONER: preload("res://assets/models/slip_schooner.glb"),
	Look.PATACHE: preload("res://assets/models/slip_patache.glb"),
	Look.XEBEC: preload("res://assets/models/slip_xebec.glb"),
	Look.AVISO: preload("res://assets/models/slip_aviso.glb"),
	Look.OUTRIGGER: preload("res://assets/models/islander_canoe_slip.glb"),
}
## Marins sur le pont.
const CREW: Dictionary[int, int] = {
	Look.FRIGATE: 15,
	Look.GALLEON: 13,
	Look.BRIG: 10,
	Look.SHIP_OF_THE_LINE: 20,
	Look.WHALER: 12,
	Look.SCHOONER: 6,
	Look.PATACHE: 7,
	Look.XEBEC: 7,
	Look.AVISO: 6,
}
const FLAGSHIPS: Dictionary[int, Look] = {
	ShipType.FRIGATE: Look.FRIGATE,
	ShipType.GALLEON: Look.GALLEON,
	ShipType.BRIG: Look.BRIG,
	ShipType.PIROGUE: Look.GREAT_PIROGUE,
}
const SMALL_SHIPS: Dictionary[int, Look] = {
	ShipType.FRIGATE: Look.SCHOONER,
	ShipType.GALLEON: Look.PATACHE,
	ShipType.BRIG: Look.XEBEC,
	ShipType.PIROGUE: Look.OUTRIGGER,
}
const BIG_SHIPS: Dictionary[int, Look] = {
	ShipClass.FRIGATE: Look.FRIGATE,
	ShipClass.GALLEON: Look.GALLEON,
	ShipClass.SHIP_OF_THE_LINE: Look.SHIP_OF_THE_LINE,
	ShipClass.WHALER: Look.WHALER,
}
## Voiles et pavillon des navires pris par les Indigènes (`tools/models/islander_cloth.py`).
const ISLANDER_CLOTH: Texture2D = preload("res://assets/models/cloth_islander.png")
## Barque de pêche de chaque camp (`tools/models/fishing_boat.js`).
const FISHING_BOATS: Dictionary[int, Look] = {
	Faction.ENGLISH: Look.FISHING_BOAT,
	Faction.FRENCH: Look.FISHING_BOAT,
	Faction.SPANISH: Look.FISHING_BOAT,
	Faction.PIRATE: Look.PIRAGUA,
	Faction.ISLANDER: Look.FISHING_CANOE,
}
## Bois et peinture de chaque coque.
const HULLS: Dictionary[String, Dictionary] = {
	"pinnace": {
		Faction.ENGLISH: preload("res://assets/models/pinnace_english.tres"),
		Faction.FRENCH: preload("res://assets/models/pinnace_french.tres"),
		Faction.SPANISH: preload("res://assets/models/pinnace_spanish.tres"),
		Faction.PIRATE: preload("res://assets/models/pinnace_pirate.tres"),
	},
	"line": {
		Faction.ENGLISH: preload("res://assets/models/line_english.tres"),
		Faction.FRENCH: preload("res://assets/models/line_french.tres"),
		Faction.SPANISH: preload("res://assets/models/line_spanish.tres"),
		Faction.PIRATE: preload("res://assets/models/line_pirate.tres"),
	},
	"galleon": {
		Faction.ENGLISH: preload("res://assets/models/galleon_english.tres"),
		Faction.FRENCH: preload("res://assets/models/galleon_french.tres"),
		Faction.SPANISH: preload("res://assets/models/galleon_spanish.tres"),
		Faction.PIRATE: preload("res://assets/models/galleon_pirate.tres"),
	},
}
const SMOKE: PackedScene = preload("res://game/ports/chimney_smoke.tscn")

## Navires aux voiles de lin brut.
const LINEN: Array[Look] = [Look.FRIGATE]

## Toiles de chaque camp : la même image, une colonne plus loin. Le lin brut est à part.
static var _cloths: Dictionary[int, ShaderMaterial] = {}


## Les Anglais n'arment pas encore de petit navire : l'aviso les attend.
static func look_of(type: int, faction: int, ship_class: int = ShipClass.NONE) -> Look:
	match ship_class:
		ShipClass.NONE:
			return FLAGSHIPS[type]
		ShipClass.SMALL:
			if faction == Faction.ENGLISH and type == ShipType.FRIGATE:
				return Look.AVISO
			return SMALL_SHIPS[type]
		ShipClass.FISHING_BOAT:
			return FISHING_BOATS[faction]
	return BIG_SHIPS[ship_class]


## Échelle de ce modèle sur la carte.
static func scale_of(look: Look, ship_class: int) -> float:
	return ModelScale.SHIP * ModelScale.SHIP_CLASSES[ship_class] * CANOE_SIZES.get(look, 1.0)


static func create(look: Look, faction: int) -> Node3D:
	var model: Node3D = FactionModels.create(SCENES[look])
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if HULLS.has(part.name):
			part.material_override = HULLS[part.name][FactionLook.of(faction)]
		elif part.name == &"cloth":
			part.material_override = cloth_of(faction, look in LINEN)
	return model


static func cloth_of(faction: int, is_linen: bool = false) -> ShaderMaterial:
	var key: int = faction * 2 + int(is_linen)
	if not _cloths.has(key):
		var cloth: ShaderMaterial = FactionModels.MATERIALS["cloth"].duplicate()
		if faction == Faction.ISLANDER:
			cloth.set_shader_parameter("cloth", ISLANDER_CLOTH)
			cloth.set_shader_parameter("picture_columns", 1.0)
		else:
			cloth.set_shader_parameter("faction_column", FlagshipPennant.FACTION_COLUMNS[faction])
		cloth.set_shader_parameter("linen", float(is_linen))
		_cloths[key] = cloth
	return _cloths[key]


## Places repérées dans le modèle par `ships.js`, dans leur ordre.
static func places(model: Node3D, kind: String) -> PackedVector3Array:
	var found: PackedVector3Array = []
	for mark: Node3D in model.find_children(kind + "_*", "Node3D", true, false):
		found.append(mark.position)
	return found


## Les fourneaux d'un baleinier fument.
static func light_fires(model: Node3D) -> void:
	for place: Vector3 in places(model, "smoke"):
		var smoke: CPUParticles3D = SMOKE.instantiate()
		smoke.position = place
		model.add_child(smoke)
