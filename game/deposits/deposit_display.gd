class_name DepositDisplay
extends Node3D
## Affiche les gisements de la carte, leur exploitation une fois bâtie, et signale
## ceux du port sélectionné.

## Distance à laquelle un clic désigne un gisement, puis part de la hauteur visible.
const CLICK_RADIUS: float = 9.0
const CLICK_SCREEN_SHARE: float = 0.03
## Ceux qu'on voit apprendre dans un camp de dressage.
const TRAINEES: int = 2
const DEPOSIT_SCENE: PackedScene = preload("res://game/deposits/deposit_node.tscn")

var _map: SeaMap
var _ports: Dictionary[int, Port] = {}
var _nodes: Dictionary[Deposit, DepositNode] = {}
var _selected_port: int = 0
var _harvest_range: float = Balance.new().harvest_range


## `ground` donne la hauteur du sol en un point de la carte.
func show_deposits(map: SeaMap, ground: Callable) -> void:
	_map = map
	for deposit: Deposit in map.deposits:
		var node: DepositNode = DEPOSIT_SCENE.instantiate()
		node.setup(ground)
		var height: float = ground.call(deposit.position)
		node.position = MapSpace.to_scene(deposit.position) + Vector3.UP * height
		add_child(node)
		node.show_deposit(deposit, DepositLayouts.of(map, deposit))
		_nodes[deposit] = node


## `herd_of` donne le troupeau d'un gisement, par son rang sur la carte, ou null.
func show_herds(herd_of: Callable) -> void:
	for index: int in _map.deposits.size():
		if _map.deposits[index].goods == Goods.FURS:
			_nodes[_map.deposits[index]].set_herd(herd_of.call(index))


func show_view(view: PlayerView) -> void:
	_ports = view.ports
	# Une exploitation dort la nuit, sauf un camp de coureurs des bois. Chez les Indigènes, il lui
	# faut aussi des ouistitis.
	var is_rest: bool = not DayCycle.is_work_time(view.balance(), view.time)
	var states: Dictionary[Deposit, int] = {}
	var works: Dictionary[Deposit, Worksite] = {}
	var balance: Balance = view.balance()
	for site: Worksite in view.worksites.values():
		if site.kind in [Worksite.Kind.EXTENSION, Worksite.Kind.UPGRADE] and site.goods != Goods.NONE:
			works[_map.deposit_for(
				view.ports[site.port_id].position, _harvest_range, site.goods
			)] = site
		if site.kind == Worksite.Kind.EXPLOITATION:
			var begun: Deposit = _map.deposit_for(
				view.ports[site.port_id].position, _harvest_range, site.goods
			)
			states[begun] = DepositNode.WORKSITE
			_nodes[begun].set_village(
				view.players[site.owner_id].faction == Faction.ISLANDER
			)
	for port: Port in view.ports.values():
		for goods: int in port.opened:
			var opened: Deposit = _map.deposit_for(port.position, _harvest_range, goods)
			states[opened] = DepositNode.OPENED
			_nodes[opened].set_village(
				view.players[port.owner_id].faction == Faction.ISLANDER
			)
			_nodes[opened].show_state(DepositNode.OPENED)
			if opened.rock == Vector2.ZERO:
				_nodes[opened].show_turn(_map.gate_turn(opened, port.position))
			_nodes[opened].show_house(
				view.players[port.owner_id].faction, port.opened_level(goods),
				_map.farm_yard(opened),
				FarmExtension.level_of(port, FarmExtension.RESERVE, goods, -1),
				FarmExtension.level_of(port, FarmExtension.beside_house(goods), goods, -1),
				FarmExtension.level_of(port, FarmExtension.BAKERY, goods, -1),
				works.get(opened),
				FarmDomain.of_farm(balance, _map, port, view.worksites_of(port.id), opened),
				port.roads, port.opened_turns.get(goods, 0)
			)
			_nodes[opened].show_growth(CropCycle.share_of(
				view.farm_cart_for(port, goods)
			) if port.owner_id == view.player_id else -1.0)
			var hands: int = _hands_at(view, port, goods)
			var is_asleep: bool = is_rest and port.night_share(balance, goods) == 0.0
			_nodes[opened].show_workers(
				view.players[port.owner_id].faction, is_asleep or hands == 0, hands
			)
	for deposit: Deposit in _nodes:
		_nodes[deposit].show_state(states.get(deposit, DepositNode.WILD))


## Combien d'ouvriers s'y voient. Un adversaire ne sait pas combien de ouistitis y travaillent.
static func _hands_at(view: PlayerView, port: Port, goods: int) -> int:
	if port.owner_id != view.player_id or view.faction_of(port.owner_id) != Faction.ISLANDER:
		return LabourersNode.TEAM
	if port.trains_marmosets and goods == Goods.FURS:
		return TRAINEES
	var cart: FarmCart = view.farm_cart_for(port, goods)
	return cart.hands if cart != null else 0


func show_event(event: MatchEvent) -> void:
	if event.type != WatchtowerSystem.FIRED:
		return
	var port: Port = _ports.get(event.data["port_id"])
	if port != null:
		var camp: Deposit = _map.deposit_for(port.position, _harvest_range, Goods.FURS)
		_nodes[camp].fire_from_tower(event.data["to"] as Vector2)


## La clôture de cette exploitation s'efface le temps de placer une extension.
func cover_fence(port_id: int, goods: int, is_covered: bool) -> void:
	var port: Port = _ports.get(port_id)
	if port != null:
		_nodes[_map.deposit_for(port.position, _harvest_range, goods)].cover_fence(is_covered)


## 0 : aucun port sélectionné.
func show_selected(port_id: int) -> void:
	_selected_port = port_id
	var in_range: Array[Deposit] = []
	if _ports.has(port_id):
		in_range = _map.deposits_within(_ports[port_id].position, _harvest_range)
	for deposit: Deposit in _nodes:
		_nodes[deposit].show_in_range(deposit in in_range)


## Gisements où le joueur peut bâtir en ce moment : eux seuls restent entourés. Une liste
## vide met fin au choix.
func show_choices(choices: Array[Deposit]) -> void:
	show_selected(_selected_port)
	for deposit: Deposit in _nodes:
		_nodes[deposit].show_choice(deposit in choices)
		if not choices.is_empty():
			_nodes[deposit].show_in_range(deposit in choices)


## Gisement que désigne le pointeur, ou rien.
func deposit_under(pointer: Vector2) -> Deposit:
	var camera: Camera3D = get_viewport().get_camera_3d()
	var origin: Vector3 = camera.project_ray_origin(pointer)
	var direction: Vector3 = camera.project_ray_normal(pointer)
	var closest: float = maxf(CLICK_RADIUS, camera.size * CLICK_SCREEN_SHARE)
	var found: Deposit = null
	for deposit: Deposit in _nodes:
		var distance: float = (_nodes[deposit].global_position - origin).cross(direction).length()
		if distance < closest:
			closest = distance
			found = deposit
	return found


func node_for(deposit: Deposit) -> DepositNode:
	return _nodes.get(deposit)
