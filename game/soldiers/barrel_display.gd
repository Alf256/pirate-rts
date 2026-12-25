class_name BarrelDisplay
extends Node3D
## Barils de poudre posés, avec leur mèche qui brille et les secondes qui restent, puis
## leur explosion.

const LABEL_COLOR: Color = Color(1.0, 0.55, 0.3)
const FUSE_COLOR: Color = Color(1.0, 0.75, 0.3)
const LABEL_HEIGHT: float = 3.2
## Plus gros que sur le dos d'un artificier : le défenseur doit le voir à temps.
const SIZE: float = 1.2
## Un éclair plus gros que celui d'une grenade.
const BLAST_SCALE: float = 2.6

var _nodes: Dictionary[int, Node3D] = {}
var _ground: Callable


## `ground` donne la hauteur du sol en un point de la carte.
func setup(ground: Callable) -> void:
	_ground = ground


func show_view(view: PlayerView) -> void:
	for barrel_id: int in _nodes.keys():
		if not view.barrels.has(barrel_id):
			_nodes[barrel_id].queue_free()
			_nodes.erase(barrel_id)
	for barrel: PowderBarrel in view.barrels.values():
		if not _nodes.has(barrel.id):
			_nodes[barrel.id] = _create(barrel.position)
		(_nodes[barrel.id].get_node("Countdown") as Label3D).text = "%d s" % ceili(barrel.time_left)


func show_event(event: MatchEvent) -> void:
	if event.type == PowderBarrelSystem.EXPLODED:
		var blast := GrenadeEffect.create(_place_at(event.data["position"] as Vector2), 0.0)
		blast.scale = Vector3.ONE * BLAST_SCALE
		add_child(blast)


func node_for(barrel_id: int) -> Node3D:
	return _nodes.get(barrel_id)


func _place_at(point: Vector2) -> Vector3:
	return MapSpace.to_scene(point) + Vector3.UP * maxf(_ground.call(point) as float, 0.0)


func _create(point: Vector2) -> Node3D:
	var node := Node3D.new()
	node.position = _place_at(point)
	add_child(node)
	var barrel: Node3D = FactionModels.create(FactionModels.POWDER_BARREL)
	barrel.scale = Vector3.ONE * SIZE
	node.add_child(barrel)
	var fuse := OmniLight3D.new()
	fuse.light_color = FUSE_COLOR
	fuse.light_energy = 3.0
	fuse.omni_range = 4.0
	fuse.position.y = 1.4 * SIZE
	node.add_child(fuse)
	var label := Label3D.new()
	label.name = "Countdown"
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = 0.05
	label.font_size = 40
	label.outline_size = 12
	label.modulate = LABEL_COLOR
	label.position.y = LABEL_HEIGHT
	node.add_child(label)
	SignScale.follow(node, [label], LABEL_HEIGHT)
	return node
