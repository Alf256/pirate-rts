class_name RelicDisplay
extends Node3D
## Oratoire en ruine où attend la relique du joueur. Il disparaît quand ses soldats l'emportent :
## la minicarte dit alors où elle est.

const SCENE: PackedScene = preload("res://assets/models/relic_shrine.glb")
const GLOW_COLOR: Color = Color(1.0, 0.8, 0.4)
const GLOW_HEIGHT: float = 1.6
const GLOW_RANGE: float = 6.0

var _shrine: Node3D
var _ground: Callable


## `ground` donne la hauteur du sol en un point de la carte.
func setup(ground: Callable) -> void:
	_ground = ground


func show_view(view: PlayerView) -> void:
	var is_waiting: bool = view.relic != null and view.relic.carrier_id == 0
	if is_waiting and _shrine == null:
		_shrine = _create()
	if _shrine == null:
		return
	_shrine.visible = is_waiting
	if is_waiting:
		var place: Vector2 = view.relic.position
		_shrine.position = (
			MapSpace.to_scene(place) + Vector3.UP * maxf(_ground.call(place) as float, 0.0)
		)


func shrine() -> Node3D:
	return _shrine


func _create() -> Node3D:
	var node: Node3D = FactionModels.create(SCENE)
	node.scale = Vector3.ONE * ModelScale.BUILDING
	# Face au joueur.
	node.rotation.y = MapSpace.to_yaw(Doorway.FRONT)
	var glow := OmniLight3D.new()
	glow.light_color = GLOW_COLOR
	glow.omni_range = GLOW_RANGE
	glow.position.y = GLOW_HEIGHT
	node.add_child(glow)
	add_child(node)
	return node
