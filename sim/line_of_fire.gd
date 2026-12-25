class_name LineOfFire
extends RefCounted
## Dit si un tir à terre passe. Une montagne, une falaise, un port ou un bâtiment
## l'arrêtent ; les arbres, non.

## Le canon et la cible dépassent un peu du sol : un simple creux n'arrête rien.
const EYE_HEIGHT: float = 2.5
## Distance entre deux mesures du sol.
const STEP: float = 2.0
## Des colons travaillent au pied d'un mur : on doit pouvoir les viser de leur côté.
const WALL_SHARE: float = 0.9


static func is_clear(state: Match, from: Vector2, to: Vector2) -> bool:
	for wall: Vector3 in LandNavigation.obstacles_of(state):
		var center := Vector2(wall.x, wall.y)
		# Le mur visé n'arrête pas le tir qui le frappe.
		if center.is_equal_approx(to):
			continue
		var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(center, from, to)
		if nearest.distance_to(center) < wall.z * WALL_SHARE:
			return false
	return is_over_ground(state, from, to)


## Sans compter les murs : un canon de port tire par-dessus sa ville.
static func is_over_ground(state: Match, from: Vector2, to: Vector2) -> bool:
	var start: float = _eye_at(state, from)
	var end: float = _eye_at(state, to)
	var samples: int = ceili(from.distance_to(to) / STEP)
	for index: int in range(1, samples):
		var share: float = float(index) / samples
		if state.map.height_at(from.lerp(to, share)) > lerpf(start, end, share):
			return false
	return true


static func _eye_at(state: Match, point: Vector2) -> float:
	return maxf(state.map.height_at(point), 0.0) + EYE_HEIGHT
