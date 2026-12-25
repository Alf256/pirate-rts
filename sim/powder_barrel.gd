class_name PowderBarrel
extends RefCounted
## Baril de poudre que des artificiers ont posé contre un bâtiment, mèche allumée.

var id: int
var owner_id: int
var position: Vector2
## Secondes avant l'explosion.
var time_left: float
## Restent chez l'hôte : port et place du bâtiment visé, et unité qui l'a posé.
var port_id: int
var building_place: Vector2
var soldiers_id: int


func to_dict() -> Dictionary:
	return {"id": id, "owner_id": owner_id, "position": position, "time_left": time_left}


static func from_dict(data: Dictionary) -> PowderBarrel:
	var barrel := PowderBarrel.new()
	barrel.id = data["id"]
	barrel.owner_id = data["owner_id"]
	barrel.position = data["position"]
	barrel.time_left = data["time_left"]
	return barrel
