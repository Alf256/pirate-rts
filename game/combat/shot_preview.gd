class_name ShotPreview
extends Node3D
## Avant de tirer : la chance de toucher des navires sélectionnés, au-dessus de l'ennemi que
## vise le pointeur ou qu'ils attaquent, celle de l'aborder, et la bonne distance de leurs canons
## autour d'eux. Au-dessus d'une baleine aussi, sans abordage.

const RANGE_COLOR: Color = Color(1.0, 0.95, 0.8, 0.3)
const GOOD_COLOR: Color = Color(0.72, 1.0, 0.6)
const BAD_COLOR: Color = Color(1.0, 0.75, 0.4)
const FAR_COLOR: Color = Color(0.85, 0.82, 0.76)
const RING_HEIGHT: float = 0.4
## Un ennemi à ce nombre de portées fait apparaître la bonne distance.
const NEAR_REACHES: float = 2.0

var _fleet: FleetDisplay
var _whales: WhaleDisplay
var _orders: OrderInput
var _view: PlayerView
var _balance := Balance.new()
var _selected: Array[int] = []
var _pointer: Vector2
## Un cercle par navire.
var _ranges: Dictionary[int, MeshInstance3D] = {}

@onready var _sign: Node3D = $Sign
@onready var _label: Label3D = $Sign/Chance


func setup(fleet: FleetDisplay, orders: OrderInput, whales: WhaleDisplay = null) -> void:
	_whales = whales
	_fleet = fleet
	_orders = orders


func _ready() -> void:
	SignScale.follow(_sign, [_label])


func set_selected(ship_ids: Array[int]) -> void:
	_selected = ship_ids


func show_view(view: PlayerView) -> void:
	_view = view
	_balance = view.balance()


func _input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse != null:
		_pointer = mouse.position


func _process(_delta: float) -> void:
	if _view == null:
		return
	var ships: Array[Ship] = _fighters()
	_show_chance(ships)
	_show_ranges(ships.filter(_has_guns))


## Ceux qui peuvent tirer ou aborder.
func _fighters() -> Array[Ship]:
	var faction: int = _view.players[_view.player_id].faction
	var ships: Array[Ship] = []
	for ship_id: int in _selected:
		var ship: Ship = _view.ships.get(ship_id)
		if (
			ship != null and ship.owner_id == _view.player_id and not ship.is_out_of_combat()
			and (_has_guns(ship) or BoardingSystem.can_board(_balance, ship, faction))
		):
			ships.append(ship)
	return ships


func _has_guns(ship: Ship) -> bool:
	return _balance.gun_reach_of(ship) > 0.0


## Pour un groupe, celle du navire qui a le plus de chances.
func _show_chance(ships: Array[Ship]) -> void:
	var target: Ship = _aimed_at(ships)
	var whale: Whale = _whale_aimed_at(ships) if target == null else null
	_sign.visible = target != null or whale != null
	if not _sign.visible:
		return
	var place: Vector2 = target.position if target != null else whale.position
	if target != null:
		_sign.position = _fleet.node_for(target.id).position
	else:
		_sign.position = _whales.node_for(whale.id).position
	var best: Ship = ships[0]
	var chance: float = 0.0
	for ship: Ship in ships:
		if whale != null and ship.ship_class == ShipClass.WHALER:
			continue
		var distance: float = ship.position.distance_to(place)
		var own: float = (
			_balance.broadside_chance(ship, distance) if target != null
			else _balance.whale_shot_chance(ship, distance)
		)
		if own > chance:
			best = ship
			chance = own
	if chance <= 0.0:
		_label.text = (
			("Hors de portée" if ships.any(_has_guns) else "") + _boarding_line(ships, target)
		).strip_edges()
		_label.modulate = FAR_COLOR
		return
	_label.text = "%d %% de toucher" % roundi(chance * 100.0) + _boarding_line(ships, target)
	var is_good: bool = best.guns.keys().any(func(gun: int) -> bool:
		return _balance.is_good_gun_distance(best, gun, best.position.distance_to(place))
	)
	_label.modulate = GOOD_COLOR if is_good else BAD_COLOR


## La chance d'aborder du navire le mieux placé, ou vide si aucun ne le peut ou sans navire visé.
func _boarding_line(ships: Array[Ship], target: Ship) -> String:
	if target == null:
		return ""
	var faction: int = _view.players[_view.player_id].faction
	var chance: float = 0.0
	for ship: Ship in ships:
		if BoardingSystem.can_board(_balance, ship, faction):
			chance = maxf(chance, _balance.boarding_chance(ship, faction, target))
	if chance <= 0.0:
		return ""
	var line: String = "\n%d %% d'aborder" % roundi(chance * 100.0)
	if BoardingSystem.is_boardable(_balance, target):
		return line
	return line + ", sous %d %% de coque" % roundi(_balance.boarding_hull_ratio * 100.0)


## L'ennemi sous le pointeur, sinon celui qu'attaque un des navires sélectionnés, ou null.
func _aimed_at(ships: Array[Ship]) -> Ship:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if ships.is_empty() or camera == null:
		return null
	var pointed: Ship = _view.ships.get(_orders.enemy_under(camera, _pointer))
	if pointed != null and not pointed.is_out_of_combat():
		return pointed
	for ship: Ship in ships:
		var target: Ship = _view.ships.get(maxi(ship.attack_target_id, ship.boarding_target_id))
		if target != null:
			return target
	return null


## La baleine sous le pointeur, sinon celle qu'attaque un des navires sélectionnés, ou null.
func _whale_aimed_at(selected: Array[Ship]) -> Whale:
	var ships: Array[Ship] = []
	ships.assign(selected.filter(func(ship: Ship) -> bool:
		return ship.ship_class != ShipClass.WHALER
	))
	var camera: Camera3D = get_viewport().get_camera_3d()
	if ships.is_empty() or camera == null or _whales == null:
		return null
	var ids: Array[int] = [_orders.whale_under(camera, _pointer)]
	for ship: Ship in ships:
		ids.append(ship.attack_target_id)
	for id: int in ids:
		var whale: Whale = _view.whales.get(id)
		if whale != null and not whale.is_under and _whales.node_for(id) != null:
			return whale
	return null


func _show_ranges(ships: Array[Ship]) -> void:
	var shown: Dictionary[int, Ship] = {}
	for ship: Ship in ships:
		if _is_enemy_near(ship):
			shown[ship.id] = ship
	for ship_id: int in _ranges.keys():
		if not shown.has(ship_id):
			_ranges[ship_id].queue_free()
			_ranges.erase(ship_id)
	for ship_id: int in shown:
		if not _ranges.has(ship_id):
			_ranges[ship_id] = _create_range(shown[ship_id])
			add_child(_ranges[ship_id])
		var node: ShipNode = _fleet.node_for(ship_id)
		_ranges[ship_id].position = Vector3(node.position.x, RING_HEIGHT, node.position.z)
		_ranges[ship_id].rotation.y = node.rotation.y


func _create_range(ship: Ship) -> MeshInstance3D:
	var radius: float = 0.0
	for gun: int in ship.guns:
		radius = maxf(
			radius, _balance.stats_of_gun(gun).good_max * _balance.factor_of(ship, &"gun_reach")
		)
	var ring := RangeRing.new()
	ring.show_range(radius, RANGE_COLOR, 0.25)
	return ring


func _is_enemy_near(ship: Ship) -> bool:
	if ship.attack_target_id < 0:
		return true
	var reach: float = _balance.gun_reach_of(ship) * NEAR_REACHES
	return _view.ships.values().any(func(other: Ship) -> bool:
		return other.owner_id != _view.player_id and _distance(ship, other) <= reach
	)


func _distance(ship: Ship, other: Ship) -> float:
	return ship.position.distance_to(other.position)
