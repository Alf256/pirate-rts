class_name LongShot
extends RefCounted
## Boulets d'un tir long, en vol. Ils vont tout droit et peuvent être esquivés.

var id: int
## Navire qui a tiré et son propriétaire à cet instant. Connus de l'hôte seul.
var ship_id: int
var owner_id: int
## Fixés au départ. Connus de l'hôte seul.
var damage: float
var position: Vector2
## De longueur 1.
var direction: Vector2
## Distance à parcourir avant de tomber à l'eau.
var remaining: float
var speed: float


func to_dict() -> Dictionary:
	return {
		"id": id, "position": position, "direction": direction, "remaining": remaining,
		"speed": speed,
	}


static func from_dict(data: Dictionary) -> LongShot:
	var shot := LongShot.new()
	shot.id = data["id"]
	shot.position = data["position"]
	shot.direction = data["direction"]
	shot.remaining = data["remaining"]
	shot.speed = data["speed"]
	return shot
