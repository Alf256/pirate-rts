class_name MapSpace
extends RefCounted
## Passage entre la carte (plane) et la scène 3D, où la mer est à la hauteur 0.

const HIGHEST_GROUND: float = 129.0
## Divise `HIGHEST_GROUND`, pour que la descente s'arrête exactement à la mer.
const GROUND_STEP: float = 1.5


static func to_scene(point: Vector2) -> Vector3:
	return Vector3(point.x, 0.0, point.y)


static func to_map(place: Vector3) -> Vector2:
	return Vector2(place.x, place.z)


## Les modèles avancent vers +X. Godot tourne dans l'autre sens que la carte.
static func to_yaw(heading: float) -> float:
	return -heading


## Point de la mer sous le pointeur, ou null si le pointeur vise le ciel.
static func under_pointer(camera: Camera3D, screen_position: Vector2) -> Variant:
	var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(
		camera.project_ray_origin(screen_position), camera.project_ray_normal(screen_position)
	)
	if hit == null:
		return null
	var point: Vector3 = hit
	return Vector2(point.x, point.z)


## Point du sol sous le pointeur, ou null. `ground` donne la hauteur du sol en un
## point de la carte.
static func ground_under_pointer(
	camera: Camera3D, screen_position: Vector2, ground: Callable
) -> Variant:
	var origin: Vector3 = camera.project_ray_origin(screen_position)
	var direction: Vector3 = camera.project_ray_normal(screen_position)
	if direction.y >= 0.0:
		return null
	# Du haut vers le bas, puis entre les deux derniers pas : une colline cache ce
	# qui est derrière elle.
	var low: float = HIGHEST_GROUND
	while low > 0.0 and _is_above(origin, direction, low, ground):
		low -= GROUND_STEP
	var high: float = low + GROUND_STEP
	for _halving: int in 5:
		var middle: float = (low + high) / 2.0
		if _is_above(origin, direction, middle, ground):
			high = middle
		else:
			low = middle
	return _at_height(origin, direction, low)


## Le rayon passe-t-il au-dessus du sol à cette hauteur ?
static func _is_above(
	origin: Vector3, direction: Vector3, height: float, ground: Callable
) -> bool:
	var level: float = ground.call(_at_height(origin, direction, height))
	return level < height


static func _at_height(origin: Vector3, direction: Vector3, height: float) -> Vector2:
	var point: Vector3 = origin + direction * ((height - origin.y) / direction.y)
	return Vector2(point.x, point.z)
