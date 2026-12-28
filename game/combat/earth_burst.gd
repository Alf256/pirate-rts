class_name EarthBurst
extends Node3D
## Un boulet frappe la terre : une gerbe de mottes, puis un peu de poussière.

const LIFETIME: float = 2.6
const CLODS := Color(0.3, 0.21, 0.14)
const DUST := Color(0.62, 0.52, 0.4, 0.3)
const SIZE: float = 0.4
## Peu de bouffées : superposées, elles cacheraient le sol.
const PUFFS: int = 6


static func create(place: Vector3) -> EarthBurst:
	var effect := EarthBurst.new()
	effect.position = place + Vector3.UP * 0.15
	return effect


func _ready() -> void:
	_burst(preload("res://game/combat/debris_burst.tscn"), CLODS, SIZE)
	_burst(preload("res://game/combat/smoke_burst.tscn"), DUST, SIZE)
	var tween: Tween = create_tween()
	tween.tween_interval(LIFETIME)
	tween.tween_callback(queue_free)


func _burst(scene: PackedScene, color: Color, size: float) -> void:
	var burst: CPUParticles3D = scene.instantiate()
	burst.color = color
	burst.scale = Vector3.ONE * size
	if color == DUST:
		burst.amount = PUFFS
	add_child(burst)
	burst.emitting = true
