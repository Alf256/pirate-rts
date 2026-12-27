class_name ImpactEffect
extends Node3D
## Arrivée des boulets : gerbes d'eau, et éclats de bois si un navire est touché.

const LIFETIME: float = 1.8
const SPLASHES: Array[Vector2] = [Vector2(-1.0, 0.6), Vector2(0.9, -0.7)]

var _hit: bool
var _delay: float
var _is_ball: bool = false


static func create(place: Vector2, hit: bool, delay: float = 0.0) -> ImpactEffect:
	var effect := ImpactEffect.new()
	effect.position = MapSpace.to_scene(place)
	effect._hit = hit
	effect._delay = delay
	return effect


## Un seul boulet, dont on ne voit pas le tireur : des éclats, ou une gerbe s'il a manqué.
static func create_ball(place: Vector2, hit: bool, delay: float) -> ImpactEffect:
	var effect: ImpactEffect = create(place, hit, delay)
	effect._is_ball = true
	return effect


func _ready() -> void:
	if _delay > 0.0:
		await get_tree().create_timer(_delay, false).timeout
	if not _is_ball:
		for offset: Vector2 in SPLASHES:
			_burst(VolleyEffect.SPLASH_SCENE, MapSpace.to_scene(offset))
	elif not _hit:
		_burst(VolleyEffect.SPLASH_SCENE, Vector3.ZERO)
	if _hit:
		_burst(VolleyEffect.DEBRIS_SCENE, Vector3.UP * VolleyEffect.HULL_HEIGHT)
	var tween: Tween = create_tween()
	tween.tween_interval(LIFETIME)
	tween.tween_callback(queue_free)


func _burst(scene: PackedScene, place: Vector3) -> void:
	var burst: CPUParticles3D = scene.instantiate()
	burst.position = place
	burst.scale = Vector3.ONE * ModelScale.SHIP
	add_child(burst)
	burst.emitting = true
