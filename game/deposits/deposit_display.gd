class_name DepositDisplay
extends Node3D
## Affiche les gisements de la carte, leur exploitation une fois bâtie, et signale
## ceux du port sélectionné.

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
		node.show_deposit(deposit)
		_nodes[deposit] = node


func show_view(view: PlayerView) -> void:
	_ports = view.ports
	var states: Dictionary[Deposit, int] = {}
	for unit: Settlers in view.settlers.values():
		var worked: Deposit = _deposit_at(unit.work_place) if unit.is_working else null
		if worked != null:
			states[worked] = DepositNode.WORKSITE
	for port: Port in view.ports.values():
		for goods: int in port.opened:
			var opened: Deposit = _map.deposit_for(port.position, _harvest_range, goods)
			states[opened] = DepositNode.OPENED
	for deposit: Deposit in _nodes:
		_nodes[deposit].show_state(states.get(deposit, DepositNode.WILD))


## Poste de travail et direction du regard des colons qui récoltent ici, ou rien si
## ce n'est pas un gisement.
func work_spot(place: Vector2) -> PackedVector2Array:
	var deposit: Deposit = _deposit_at(place)
	return PackedVector2Array() if deposit == null else _nodes[deposit].work_spot()


## 0 : aucun port sélectionné.
func show_selected(port_id: int) -> void:
	var in_range: Array[Deposit] = []
	if _ports.has(port_id):
		in_range = _map.deposits_within(_ports[port_id].position, _harvest_range)
	for deposit: Deposit in _nodes:
		_nodes[deposit].show_in_range(deposit in in_range)


func _deposit_at(place: Vector2) -> Deposit:
	for deposit: Deposit in _nodes:
		if deposit.position.is_equal_approx(place):
			return deposit
	return null


func node_for(deposit: Deposit) -> DepositNode:
	return _nodes.get(deposit)
