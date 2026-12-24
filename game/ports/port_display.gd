class_name PortDisplay
extends Node3D
## Affiche les ports de la vue reçue.

## Des colons ont défriché jusqu'à cette distance du port.
signal ground_taken(center: Vector2, radius: float)

const PORT_SCENE: PackedScene = preload("res://game/ports/port_node.tscn")

## Distances où l'on cherche la mer autour d'un port.
const SEA_PROBES: Array[float] = [8.0, 16.0, 24.0]
const PROBE_DIRECTIONS: int = 24
## La clairière s'élargit d'autant à chaque terrain défriché.
const PLOT_WIDTH: float = 1.6

var _map: SeaMap = SeaMap.open_sea()
var _ground: Callable
var _nodes: Dictionary[int, PortNode] = {}
var _own_ids: Array[int] = []
## Terrains défrichés déjà montrés, par port.
var _cleared_plots: Dictionary[int, int] = {}


## `ground` donne la hauteur du sol en un point de la carte.
func setup(map: SeaMap, ground: Callable) -> void:
	_map = map
	_ground = ground


func show_view(view: PlayerView) -> void:
	var balance: Balance = view.balance()
	for port: Port in view.ports.values():
		var faction: int = view.players[port.owner_id].faction
		if not _nodes.has(port.id):
			var node: PortNode = PORT_SCENE.instantiate()
			node.position = MapSpace.to_scene(port.position)
			add_child(node)
			node.face(_seaward(port.position), _ground)
			node.set_faction(faction)
			node.set_enemy(port.owner_id != view.player_id)
			_nodes[port.id] = node
			if port.owner_id == view.player_id:
				_own_ids.append(port.id)
		_nodes[port.id].show_level(port.level)
		_nodes[port.id].show_buildings(port.buildings)
		_nodes[port.id].show_worksites(view.settlers_of(port.id))
		_nodes[port.id].show_free_plots(port.cleared_plots - port.buildings.size())
		if port.cleared_plots > _cleared_plots.get(port.id, 0):
			_cleared_plots[port.id] = port.cleared_plots
			ground_taken.emit(port.position, clearing_radius(port.cleared_plots))
		if port.owner_id == view.player_id and not port.harvestable.is_empty():
			_nodes[port.id].show_stockpile(
				port, view.settlers_of(port.id), port.stockpile_limit(balance)
			)
		if port.owner_id == view.player_id:
			_nodes[port.id].show_construction(port)


## Distance du port à la lisière de la forêt.
static func clearing_radius(cleared_plots: int) -> float:
	return Vegetation.CLEARING + PLOT_WIDTH * cleared_plots


## Où des colons occupés travaillent, tournés vers leur ouvrage.
func worksite(settlers: Settlers) -> Transform3D:
	return _nodes[settlers.port_id].worksite(
		settlers, clearing_radius(_cleared_plots.get(settlers.port_id, 0) as int)
	)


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
