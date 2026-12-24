class_name MatchCamera
extends Camera3D
## Vue isométrique fixe, centrée sur un point de la carte.

const OFFSET: Vector3 = Vector3(100.0, 100.0, 100.0)


func look_at_map(point: Vector2) -> void:
	var center: Vector3 = MapSpace.to_scene(point)
	look_at_from_position(center + OFFSET, center)
