class_name WindDisplay
extends Node
## Donne le vent de la mer aux voiles, aux drapeaux, aux arbres et aux fumées, en
## l'adoucissant entre deux vues.

## Part de l'écart rattrapée en une seconde.
const EASE: float = 4.0

var _wanted: float
var _heading: float
var _is_blowing: bool = false


func show_view(view: PlayerView) -> void:
	_wanted = view.wind.heading
	if not _is_blowing:
		_heading = _wanted
		_is_blowing = true
		StormWind.set_sea_way(Vector2.from_angle(_heading))


func _process(delta: float) -> void:
	if _is_blowing:
		_heading = lerp_angle(_heading, _wanted, minf(EASE * delta, 1.0))
		StormWind.set_sea_way(Vector2.from_angle(_heading))


## Le vent s'arrête avec la partie.
func _exit_tree() -> void:
	StormWind.set_sea_way(Vector2.ZERO)
