class_name Wake
extends MeshInstance3D
## Écume d'un navire : elle s'allonge avec sa vitesse et suit ses virages.

## Secondes que met l'écume à suivre un changement d'allure.
const INERTIA: float = 0.8
const MAX_BEND: float = 0.08

var strength: float = 0.0

var _bend: float = 0.0
var _full_speed: float = Balance.new().ship_speed


## Vitesse en unités par seconde, virage en radians par seconde.
func follow(speed: float, turn: float, delta: float) -> void:
	var weight: float = 1.0 - exp(-delta / INERTIA)
	strength = lerpf(strength, clampf(speed / _full_speed, 0.0, 1.0), weight)
	var bend: float = clampf(turn / maxf(speed, 1.0), -MAX_BEND, MAX_BEND)
	_bend = lerpf(_bend, bend, weight)
	set_instance_shader_parameter(&"speed", strength)
	set_instance_shader_parameter(&"bend", _bend)
