class_name CollapseEffect
extends Node3D
## Un bâtiment s'écroule : de la fumée et des débris, puis plus rien.

const LIFETIME: float = 2.6
const HEIGHTS: Array[float] = [0.6, 2.2, 3.8]
const SMOKE_SCENE: PackedScene = preload("res://game/combat/smoke_burst.tscn")
const DEBRIS_SCENE: PackedScene = preload("res://game/combat/debris_burst.tscn")


static func create(place: Vector2, ground: Callable) -> CollapseEffect:
	var effect := CollapseEffect.new()
	effect.position = MapSpace.to_scene(place) + (
		Vector3.UP * maxf(ground.call(place) as float, 0.0)
	)
	return effect


func _ready() -> void:
	for height: float in HEIGHTS:
		for scene: PackedScene in [SMOKE_SCENE, DEBRIS_SCENE]:
			var burst: CPUParticles3D = scene.instantiate()
			burst.position.y = height
			burst.scale = Vector3.ONE * ModelScale.SHIP
			add_child(burst)
			burst.emitting = true
	create_tween().tween_callback(queue_free).set_delay(LIFETIME)
