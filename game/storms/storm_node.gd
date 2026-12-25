class_name StormNode
extends MeshInstance3D
## Nuages, pluie et éclairs autour de la zone de ralentissement.
## Le contour visuel irrégulier ne représente pas exactement le rayon de simulation.

const FADE_TIME: float = 2.0
## Au-dessus des vagues et sous les coques.
const HEIGHT: float = 0.3
## Part de l'écart avec l'hôte rattrapée en une seconde.
const CATCH_UP: float = 3.0

var _velocity: Vector3
var _error: Vector3


func start(storm: Storm) -> void:
	position = _place(storm)
	set_instance_shader_parameter(&"weather_seed", float(storm.id % 1024) * 0.137)
	scale = Vector3(storm.radius, 1.0, storm.radius)
	_fade(0.0, 1.0)


func show_storm(storm: Storm) -> void:
	_velocity = MapSpace.to_scene(storm.velocity)
	_error = _place(storm) - position


func fade_out() -> void:
	_fade(1.0, 0.0).tween_callback(queue_free)


## Avance entre deux vues, puis corrige l'écart en douceur.
func _process(delta: float) -> void:
	var correction: Vector3 = _error * minf(CATCH_UP * delta, 1.0)
	_error -= correction
	position += _velocity * delta + correction


func _place(storm: Storm) -> Vector3:
	return MapSpace.to_scene(storm.position) + Vector3.UP * HEIGHT


func _fade(from: float, to: float) -> Tween:
	var tween: Tween = create_tween()
	tween.tween_method(
		func(value: float) -> void: set_instance_shader_parameter(&"strength", value),
		from, to, FADE_TIME
	)
	return tween
