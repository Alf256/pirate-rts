class_name Town
extends Node3D
## Maisons semées autour d'un port. Purement visuel.

const COUNT: int = 16
const MIN_RADIUS: float = 6.5
const MAX_RADIUS: float = 12.5
const SPACING: float = 2.9
const LOWEST_GROUND: float = 0.6
const ATTEMPTS: int = 200
## Le quai et la mer restent libres : une maison s'écarte au moins de cet angle
## de la direction du large.
const SEAWARD_ANGLE: float = 1.15


## `ground` donne la hauteur du sol en un point de la carte, `seaward` la
## direction du large.
func build(faction: int, center: Vector2, seaward: Vector2, ground: Callable) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = hash(center)
	var places: Array[Vector2] = []
	for _attempt: int in ATTEMPTS:
		if places.size() == COUNT:
			return
		var angle: float = random.randf_range(SEAWARD_ANGLE, TAU - SEAWARD_ANGLE)
		var place: Vector2 = seaward.normalized().rotated(angle) * random.randf_range(
			MIN_RADIUS, MAX_RADIUS
		)
		var height: float = ground.call(center + place)
		if height < LOWEST_GROUND or places.any(
			func(other: Vector2) -> bool: return other.distance_to(place) < SPACING
		):
			continue
		places.append(place)
		var models: Array = FactionModels.HOUSES[faction]
		var house: Node3D = FactionModels.create(models[random.randi() % models.size()])
		house.position = MapSpace.to_scene(place) + Vector3.UP * height
		# Les façades suivent la rue qui entoure le port.
		house.rotation.y = MapSpace.to_yaw(place.angle()) + random.randf_range(-0.2, 0.2)
		house.scale = Vector3.ONE * ModelScale.HOUSE
		add_child(house)
