class_name RoadDisplay
extends Node3D
## Affiche les routes des ports et les porteurs de la vue reçue.

## Une route passe maintenant ici.
signal ground_taken(center: Vector2, radius: float)

const PORTERS_SCENE: PackedScene = preload("res://game/settlers/settlers_node.tscn")
const CLEARING: float = 1.4

var _ground: Callable
## Par port : ses rubans, et les routes qu'ils montrent.
var _ribbons: Dictionary[int, Node3D] = {}
var _roads: Dictionary[int, Array] = {}
var _porters: Dictionary[int, SettlersNode] = {}


## `ground` donne la hauteur du sol en un point de la carte.
func setup(ground: Callable) -> void:
	_ground = ground


func show_view(view: PlayerView) -> void:
	for port: Port in view.ports.values():
		if _roads.get(port.id, []) != port.roads:
			_lay(port)
	for porters_id: int in _porters.keys():
		if not view.porters.has(porters_id):
			_porters[porters_id].queue_free()
			_porters.erase(porters_id)
	for porters: Porters in view.porters.values():
		_show_porters(porters, view.players[porters.owner_id].faction)


func _lay(port: Port) -> void:
	if _ribbons.has(port.id):
		_ribbons[port.id].queue_free()
	_ribbons[port.id] = Node3D.new()
	add_child(_ribbons[port.id])
	_roads[port.id] = port.roads
	for road: PackedVector2Array in port.roads:
		_ribbons[port.id].add_child(RoadMesh.build(road, _ground))
		for point: Vector2 in RoadMesh.spread(road, CLEARING):
			ground_taken.emit(point, CLEARING)


func _show_porters(porters: Porters, faction: int) -> void:
	var place: Vector3 = MapSpace.to_scene(porters.position) + (
		Vector3.UP * maxf(_ground.call(porters.position) as float, 0.0)
	)
	if not _porters.has(porters.id):
		var node: SettlersNode = PORTERS_SCENE.instantiate()
		node.is_plain = true
		add_child(node)
		node.position = place
		node.set_faction(faction)
		node.show_count(Porters.COUNT, true)
		_porters[porters.id] = node
	_porters[porters.id].show_state(place, porters.carried, not porters.is_outside())


func porters_node(porters_id: int) -> SettlersNode:
	return _porters.get(porters_id)


func road_count(port_id: int) -> int:
	return _ribbons[port_id].get_child_count() if _ribbons.has(port_id) else 0
