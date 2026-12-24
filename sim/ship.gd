class_name Ship
extends RefCounted

var id: int
var owner_id: int
var position: Vector2
## Cap en radians : 0 vers +X, sens positif de +X vers +Y.
var heading: float = 0.0
var hull: float
var has_cargo: bool = false
var has_explorer: bool = false
var has_destination: bool = false
var destination: Vector2
## Étapes restantes et destination pour laquelle elles ont été calculées.
## Gérées par MovementSystem et connues de l'hôte seul.
var route: Array[Vector2] = []
var route_destination: Vector2


func forward() -> Vector2:
	return Vector2.from_angle(heading)


## Un adversaire ne reçoit pas la destination du navire.
func to_dict(for_owner: bool) -> Dictionary:
	var data: Dictionary = {
		"id": id,
		"owner_id": owner_id,
		"position": position,
		"heading": heading,
		"hull": hull,
		"has_cargo": has_cargo,
		"has_explorer": has_explorer,
	}
	if for_owner and has_destination:
		data["destination"] = destination
	return data


static func from_dict(data: Dictionary) -> Ship:
	var ship := Ship.new()
	ship.id = data["id"]
	ship.owner_id = data["owner_id"]
	ship.position = data["position"]
	ship.heading = data["heading"]
	ship.hull = data["hull"]
	ship.has_cargo = data["has_cargo"]
	ship.has_explorer = data["has_explorer"]
	ship.has_destination = data.has("destination")
	if ship.has_destination:
		ship.destination = data["destination"]
	return ship
