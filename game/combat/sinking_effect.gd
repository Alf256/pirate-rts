class_name SinkingEffect
extends Node3D
## Un navire qui se couche et s'enfonce, dans la fumée et les débris.

const SHIP_SCENE: PackedScene = preload("res://game/ships/ship_node.tscn")
const SMOKE_SCENE: PackedScene = preload("res://game/combat/smoke_burst.tscn")
const SPLASH_SCENE: PackedScene = preload("res://game/combat/splash_burst.tscn")
const DEBRIS_SCENE: PackedScene = preload("res://game/combat/debris_burst.tscn")
const SMOKE_COLOR: Color = Color(0.32, 0.29, 0.27)
const DURATION: float = 3.5
const DEPTH: float = 10.0 * ModelScale.SHIP
const ROLL: float = 1.1
## Le long de la coque, de la poupe à la proue.
const SPLASH_PLACES: Array[float] = [-3.0, 2.5, 0.0]
const SPLASH_START: float = 1.3
const SPLASH_GAP: float = 0.4

var _type: int
var _faction: int
var _ship_class: int
var _broadside: Dictionary[int, int] = {}


static func create(
	map_position: Vector2, heading: float, type: int, faction: int,
	ship_class: int = ShipClass.NONE, broadside: Dictionary = {}
) -> SinkingEffect:
	var effect := SinkingEffect.new()
	effect.position = MapSpace.to_scene(map_position)
	effect.rotation.y = MapSpace.to_yaw(heading)
	effect._type = type
	effect._faction = faction
	effect._ship_class = ship_class
	effect._broadside.assign(broadside)
	return effect


func _ready() -> void:
	var wreck: ShipNode = SHIP_SCENE.instantiate()
	add_child(wreck)
	wreck.set_look(_type, _faction, _ship_class)
	wreck.show_guns(_broadside)
	wreck.show_hull(0.0)
	(wreck.get_node("Wake") as Wake).hide()
	_burst(DEBRIS_SCENE, Vector3.UP * 2.0)
	_burst(SMOKE_SCENE, Vector3.UP * 2.5).color = SMOKE_COLOR
	var tween: Tween = create_tween().set_parallel().set_ease(Tween.EASE_IN)
	tween.set_trans(Tween.TRANS_QUAD)
	tween.tween_property(wreck, "position:y", -DEPTH, DURATION)
	tween.tween_property(wreck, "rotation:x", ROLL, DURATION)
	# L'eau se referme sur la coque.
	for index: int in SPLASH_PLACES.size():
		tween.tween_callback(_burst.bind(SPLASH_SCENE, Vector3.RIGHT * SPLASH_PLACES[index])) \
			.set_delay(SPLASH_START + index * SPLASH_GAP)
	tween.chain().tween_callback(queue_free)


func _burst(scene: PackedScene, place: Vector3) -> CPUParticles3D:
	var burst: CPUParticles3D = scene.instantiate()
	burst.position = place * ModelScale.SHIP
	burst.scale = Vector3.ONE * ModelScale.SHIP
	add_child(burst)
	burst.emitting = true
	return burst
