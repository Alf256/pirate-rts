class_name GrenadeEffect
extends Node3D
## Des grenades éclatent : un éclair et de la fumée, puis plus rien.

## Bien plus petit qu'un tir de canon.
const SIZE: float = 0.35
const LIFETIME: float = 2.4
const BURSTS: Array[PackedScene] = [
	preload("res://game/combat/flash_burst.tscn"),
	preload("res://game/combat/smoke_burst.tscn"),
]

var _delay: float


static func create(place: Vector3, delay: float) -> GrenadeEffect:
	var effect := GrenadeEffect.new()
	effect.position = place + Vector3.UP * 0.4
	effect._delay = delay
	return effect


func _ready() -> void:
	var tween: Tween = create_tween()
	tween.tween_interval(_delay)
	tween.tween_callback(_burst)
	tween.tween_interval(LIFETIME)
	tween.tween_callback(queue_free)


func _burst() -> void:
	for scene: PackedScene in BURSTS:
		var burst: CPUParticles3D = scene.instantiate()
		burst.scale = Vector3.ONE * SIZE
		add_child(burst)
		burst.emitting = true
