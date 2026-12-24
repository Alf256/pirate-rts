class_name MapSpace
extends RefCounted
## Passage entre la carte (plane) et la scène 3D, où la mer est à la hauteur 0.


static func to_scene(point: Vector2) -> Vector3:
	return Vector3(point.x, 0.0, point.y)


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
