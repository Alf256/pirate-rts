class_name DepositDisplay
extends Node3D
## Affiche les gisements de la carte et signale ceux du port sélectionné.

const DEPOSIT_SCENE: PackedScene = preload("res://game/deposits/deposit_node.tscn")

var _map: SeaMap
var _ports: Dictionary[int, Port] = {}
var _nodes: Dictionary[Deposit, DepositNode] = {}
var _harvest_range: float = Balance.new().harvest_range


## `ground` donne la hauteur du sol en un point de la carte.
func show_deposits(map: SeaMap, ground: Callable) -> void:
	_map = map
	for deposit: Deposit in map.deposits:
		var node: DepositNode = DEPOSIT_SCENE.instantiate()
		var height: float = ground.call(deposit.position)
		node.position = MapSpace.to_scene(deposit.position) + Vector3.UP * height
		add_child(node)
		node.show_goods(deposit.goods)
		_nodes[deposit] = node


func show_view(view: PlayerView) -> void:
	_ports = view.ports


## 0 : aucun port sélectionné.
func show_selected(port_id: int) -> void:
	var in_range: Array[Deposit] = []
	if _ports.has(port_id):
		in_range = _map.deposits_within(_ports[port_id].position, _harvest_range)
	for deposit: Deposit in _nodes:
		_nodes[deposit].show_in_range(deposit in in_range)


func node_for(deposit: Deposit) -> DepositNode:
	return _nodes.get(deposit)
