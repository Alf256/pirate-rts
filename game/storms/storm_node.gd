class_name StormNode
extends MeshInstance3D
## Mer démontée, nuages, pluie et éclairs sur la zone exacte où les navires sont
## ralentis. La mer sombre couvre la zone ; le reste s'élève au-dessus.

const FADE_TIME: float = 2.0
## Au-dessus des vagues et sous les coques.
const HEIGHT: float = 0.3
## Part de l'écart avec l'hôte rattrapée en une seconde.
const CATCH_UP: float = 3.0
## Temps moyen entre deux éclairs, et durée de l'un d'eux.
const BOLT_WAIT: float = 3.2
const BOLT_TIME: float = 0.45

var _velocity: Vector3
var _error: Vector3
var _radius: float = 1.0
var _time_to_bolt: float = BOLT_WAIT
var _bolt_age: float = BOLT_TIME
var _random := RandomNumberGenerator.new()

@onready var _clouds: StormClouds = $Clouds
@onready var _rain: MeshInstance3D = $Rain
@onready var _bolt: MeshInstance3D = $Bolt
@onready var _parts: Array[GeometryInstance3D] = [self, _clouds, _rain, _bolt]


func start(storm: Storm) -> void:
	_radius = storm.radius
	_random.seed = storm.id
	position = _place(storm)
	scale = Vector3(_radius, 1.0, _radius)
	_clouds.gather(storm.id)
	_fade(0.0, 1.0)


func show_storm(storm: Storm) -> void:
	_velocity = MapSpace.to_scene(storm.velocity)
	_error = _place(storm) - position


## Les nuages s'écartent devant les navires que le joueur voit.
func show_ships(ships: Dictionary[int, Vector2]) -> void:
	var near: Dictionary[int, Vector2] = {}
	var center := Vector2(position.x, position.z)
	for ship_id: int in ships:
		if ships[ship_id].distance_to(center) < _radius * 1.8:
			near[ship_id] = ships[ship_id]
	_clouds.part_over(near)


func fade_out() -> void:
	_fade(1.0, 0.0).tween_callback(queue_free)


## Avance entre deux vues, puis corrige l'écart en douceur.
func _process(delta: float) -> void:
	var correction: Vector3 = _error * minf(CATCH_UP * delta, 1.0)
	_error -= correction
	position += _velocity * delta + correction
	_clouds.drift(delta)
	_strike(delta)


## De temps en temps, un éclair tombe et illumine les nuages voisins.
func _strike(delta: float) -> void:
	_bolt_age += delta
	_time_to_bolt -= delta
	if _time_to_bolt <= 0.0:
		_time_to_bolt = BOLT_WAIT * _random.randf_range(0.4, 1.6)
		_bolt_age = 0.0
		var place: Vector2 = Vector2.from_angle(_random.randf() * TAU) * _random.randf_range(0.2, 0.8)
		_bolt.position = MapSpace.to_scene(place)
		_bolt.set_instance_shader_parameter(&"seed", _random.randf())
		_clouds.light(place)
	# Deux lueurs coup sur coup, puis la nuit revient.
	var share: float = clampf(_bolt_age / BOLT_TIME, 0.0, 1.0)
	var flash: float = (1.0 - share) * (0.35 if share > 0.2 and share < 0.35 else 1.0)
	for part: GeometryInstance3D in _parts:
		part.set_instance_shader_parameter(&"flash", flash)
	_bolt.visible = share < 1.0


func _place(storm: Storm) -> Vector3:
	return MapSpace.to_scene(storm.position) + Vector3.UP * HEIGHT


func _fade(from: float, to: float) -> Tween:
	var tween: Tween = create_tween()
	tween.tween_method(_show_strength, from, to, FADE_TIME)
	return tween


func _show_strength(value: float) -> void:
	for part: GeometryInstance3D in _parts:
		part.set_instance_shader_parameter(&"strength", value)
