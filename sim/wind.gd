class_name Wind
extends RefCounted
## Vent de la mer : le même partout et pour tous. Il tourne de temps en temps et fait
## gagner ou perdre de la vitesse aux navires. Son prochain cap reste chez l'hôte.

## Sens où il souffle, en radians, comme le cap d'un navire.
var heading: float = 0.0
## Secondes avant qu'il se remette à tourner.
var time_left: float = 0.0
## Reste à tourner, en radians, et vitesse à laquelle il tourne.
var turn_left: float = 0.0
var turn_rate: float = 0.0


func way() -> Vector2:
	return Vector2.from_angle(heading)


func to_dict() -> Dictionary:
	return {"heading": heading, "time_left": time_left}


static func from_dict(data: Dictionary) -> Wind:
	var wind := Wind.new()
	wind.heading = data["heading"]
	wind.time_left = data["time_left"]
	return wind
