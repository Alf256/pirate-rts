class_name Storm
extends RefCounted
## Zone de mauvais temps qui traverse la mer et ralentit tous les navires.

## Numérotées à part : le compteur commun de Match dirait à tous combien de
## navires ont été construits entre deux tempêtes.
var id: int
var position: Vector2
var radius: float
## Déplacement en unités par seconde.
var velocity: Vector2
## Reste chez l'hôte.
var time_left: float


func covers(point: Vector2) -> bool:
	return position.distance_squared_to(point) <= radius * radius


func to_dict() -> Dictionary:
	return {"id": id, "position": position, "radius": radius, "velocity": velocity}


static func from_dict(data: Dictionary) -> Storm:
	var storm := Storm.new()
	storm.id = data["id"]
	storm.position = data["position"]
	storm.radius = data["radius"]
	storm.velocity = data["velocity"]
	return storm
