class_name ShipSlip
extends Node3D
## Navire sur sa cale de construction, à côté du port.

## Stades où la coque, puis les mâts et les voiles, arrivent sur les membrures.
const HULL_STAGE: int = 3
const MAST_STAGE: int = 4
## Du port au milieu de la cale, vers la mer puis de côté.
const REACH: Array[float] = [3.0, 5.0, 7.0, 9.0]
const ASIDE: float = 10.0
const HALF_LENGTH: float = 4.2
const HALF_WIDTH: float = 2.4
## Hauteur du tablier au-dessus de la mer, et sous l'origine du modèle.
const DECK_HEIGHT: float = 0.8
const DECK_DEPTH: float = 0.97
## Un bâtiment plus proche que cela gêne la cale.
const CLEARANCE: float = 7.5
## La caméra regarde toujours depuis là : du côté opposé, le port cacherait la cale.
const TOWARDS_CAMERA: Vector2 = Vector2(1, 1)
const HIDDEN_COST: float = 1.5

var _frame: Node3D
var _ship: Node3D


func build(faction: int) -> void:
	var type: int = ShipType.of_faction(faction)
	_frame = FactionModels.create(FactionModels.SLIPS[type])
	_ship = FactionModels.create(FactionModels.ship_scene(type, faction))
	add_child(_frame)
	add_child(_ship)
	scale = Vector3.ONE * ModelScale.SHIP * ModelScale.SHIP_CLASSES[ShipClass.SMALL]


## Choisit une place près du port, l'avant vers la mer : la plus basse, devant le port
## et loin des bâtiments. `ground` donne la hauteur du sol en un point de la carte.
func settle(yaw: float, ground: Callable, buildings: PackedVector2Array) -> void:
	var port: Vector2 = MapSpace.to_map((get_parent() as Node3D).global_position)
	var forward: Vector2 = MapSpace.to_map(Vector3.RIGHT.rotated(Vector3.UP, yaw))
	var best: float = INF
	for reach: float in REACH:
		for side: float in [-1.0, 1.0]:
			var place: Vector2 = port + forward * reach + forward.orthogonal() * side * ASIDE
			var height: float = _highest_ground(place, forward, ground)
			var cost: float = maxf(height, DECK_HEIGHT) + reach * 0.05
			if (place - port).dot(TOWARDS_CAMERA) < 0.0:
				cost += HIDDEN_COST
			for building: Vector2 in buildings:
				cost += 10.0 if building.distance_to(place) < CLEARANCE else 0.0
			if cost < best:
				best = cost
				position = MapSpace.to_scene(place - port)
				position.y = maxf(height + 0.1, DECK_HEIGHT) + DECK_DEPTH
	rotation.y = yaw


## `progress` : part du navire déjà construite, de 0 à 1.
func show_progress(progress: float) -> void:
	var stage: int = ConstructionStage.of(progress)
	ConstructionStage.show_layers(_frame, stage)
	_ship.visible = stage >= HULL_STAGE
	for part: MeshInstance3D in _ship.find_children("*", "MeshInstance3D", true, false):
		part.visible = stage >= MAST_STAGE or _is_hull(part)


## La coque porte le nom de sa civilisation ; le reste, celui de sa matière.
static func _is_hull(part: MeshInstance3D) -> bool:
	var paint: String = part.material_override.resource_path.get_file().get_basename()
	return paint.get_slice("_", 0) in ["pinnace", "galleon"] and not paint.ends_with("rigging")


static func _highest_ground(place: Vector2, forward: Vector2, ground: Callable) -> float:
	var highest: float = -INF
	for along: float in [-1.0, 0.0, 1.0]:
		for across: float in [-1.0, 0.0, 1.0]:
			var point: Vector2 = place + forward * along * HALF_LENGTH
			highest = maxf(highest, ground.call(
				point + forward.orthogonal() * across * HALF_WIDTH
			) as float)
	return highest
