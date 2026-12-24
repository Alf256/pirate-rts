class_name Voyage
extends RefCounted
## Séjour d'un navire en Europe. Le navire quitte Match.ships pendant ce temps :
## aucun autre système ne peut l'atteindre.

var ship: Ship
var time_left: float
## Sur le bord Europe.
var return_point: Vector2


func to_dict() -> Dictionary:
	return {"ship": ship.to_dict(true), "time_left": time_left, "return_point": return_point}


static func from_dict(data: Dictionary) -> Voyage:
	var voyage := Voyage.new()
	voyage.ship = Ship.from_dict(data["ship"] as Dictionary)
	voyage.time_left = data["time_left"]
	voyage.return_point = data["return_point"]
	return voyage
