class_name PortDisplay
extends Node3D
## Affiche les ports de la vue reçue.

## Un bâtiment vient d'être bâti à cet endroit.
signal ground_taken(center: Vector2, radius: float)

const PORT_SCENE: PackedScene = preload("res://game/ports/port_node.tscn")

## Distances où l'on cherche la mer autour d'un port.
const SEA_PROBES: Array[float] = [8.0, 16.0, 24.0]
const PROBE_DIRECTIONS: int = 24
## Un bâtiment et la place d'en faire le tour.
const BUILDING_RADIUS: float = 2.6

var _map: SeaMap = SeaMap.open_sea()
var _nodes: Dictionary[int, PortNode] = {}
var _own_ids: Array[int] = []


func setup(map: SeaMap) -> void:
	_map = map


func show_view(view: PlayerView) -> void:
	for port: Port in view.ports.values():
		var faction: int = view.players[port.owner_id].faction
		if not _nodes.has(port.id):
			var node: PortNode = PORT_SCENE.instantiate()
			node.position = MapSpace.to_scene(port.position)
			add_child(node)
			node.face(_seaward(port.position))
			node.set_faction(faction)
			node.set_enemy(port.owner_id != view.player_id)
			_nodes[port.id] = node
			if port.owner_id == view.player_id:
				_own_ids.append(port.id)
		_nodes[port.id].show_level(port.level)
		for model: Node3D in _nodes[port.id].show_buildings(port.buildings):
			ground_taken.emit(
				Vector2(model.global_position.x, model.global_position.z), BUILDING_RADIUS
			)
		if port.owner_id == view.player_id and not port.harvestable.is_empty():
			_nodes[port.id].show_stockpile(port, view.settlers_of(port.id))
		if port.owner_id == view.player_id:
			_nodes[port.id].show_construction(port)


## 0 : aucun port sélectionné.
func show_selected(selected_id: int) -> void:
	for port_id: int in _own_ids:
		_nodes[port_id].show_selected(port_id == selected_id)


func node_for(port_id: int) -> PortNode:
	return _nodes.get(port_id)


## Direction moyenne de l'eau autour du port.
func _seaward(port_position: Vector2) -> Vector2:
	var sum := Vector2.ZERO
	for index: int in PROBE_DIRECTIONS:
		var direction := Vector2.from_angle(TAU * index / PROBE_DIRECTIONS)
		for distance: float in SEA_PROBES:
			if not _map.is_land(port_position + direction * distance):
				sum += direction
	return sum
