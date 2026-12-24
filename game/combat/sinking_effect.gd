class_name SinkingEffect
extends Node3D
## Un navire qui se couche et s'enfonce.

const SHIP_SCENE: PackedScene = preload("res://game/ships/ship_node.tscn")
const DURATION: float = 3.5
const DEPTH: float = 10.0
const ROLL: float = 1.1

var _faction: int


static func create(map_position: Vector2, heading: float, faction: int) -> SinkingEffect:
	var effect := SinkingEffect.new()
	effect.position = MapSpace.to_scene(map_position)
	effect.rotation.y = MapSpace.to_yaw(heading)
	effect._faction = faction
	return effect


func _ready() -> void:
	var wreck: ShipNode = SHIP_SCENE.instantiate()
	add_child(wreck)
	wreck.set_faction(_faction)
	wreck.show_hull(0.0)
	var tween: Tween = create_tween().set_parallel().set_ease(Tween.EASE_IN)
	tween.set_trans(Tween.TRANS_QUAD)
	tween.tween_property(wreck, "position:y", -DEPTH, DURATION)
	tween.tween_property(wreck, "rotation:x", ROLL, DURATION)
	tween.chain().tween_callback(queue_free)
