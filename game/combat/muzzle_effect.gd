class_name MuzzleEffect
extends Node3D
## Départ d'un tir long : éclair et fumée à la bouche des canons.

const LIFETIME: float = 2.4


static func create(from: Vector2, direction: Vector2) -> MuzzleEffect:
	var effect := MuzzleEffect.new()
	effect.position = (
		MapSpace.to_scene(from + direction * VolleyEffect.MUZZLE)
		+ Vector3.UP * VolleyEffect.SHIP_GUNS_HEIGHT
	)
	effect.rotation.y = MapSpace.to_yaw(direction.angle())
	return effect


func _ready() -> void:
	for scene: PackedScene in [VolleyEffect.FLASH_SCENE, VolleyEffect.SMOKE_SCENE]:
		var burst: CPUParticles3D = scene.instantiate()
		burst.scale = Vector3.ONE * ModelScale.GUN_SMOKE * 1.4
		add_child(burst)
		burst.emitting = true
	var tween: Tween = create_tween()
	tween.tween_interval(LIFETIME)
	tween.tween_callback(queue_free)
