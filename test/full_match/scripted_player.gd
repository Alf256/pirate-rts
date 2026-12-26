class_name ScriptedPlayer
extends RefCounted
## Joueur scripté pour les tests de partie entière. Comme un vrai joueur, il ne
## connaît que sa vue et la carte, et n'agit que par des ordres.

## Seul refus normal : le brouillard cache qu'un autre a réservé l'emplacement.
const EXPECTED_REFUSAL: String = "déjà réservé"
const REPAIR_BELOW: float = 0.4
## Il n'a pas d'atelier, et les niveaux suivants demandent du rhum et de la toile.
const LAST_PORT_LEVEL: int = 3
const PATROL_X: float = 420.0
const PATROL_HEIGHTS: Array[float] = [-60.0, 200.0, 60.0, -200.0]

## Un marchand imprudent exporte avec son seul navire et ne construit rien avant
## d'avoir perdu son navire amiral.
var is_reckless: bool = false
var unexpected_refusals: Array[String] = []

var _simulation: Simulation
var _player_id: int
var _balance: Balance
var _map: SeaMap
var _patrol_index: int = 0
## Vue gardée jusqu'au prochain ordre : la copier coûte cher.
var _cached_view: PlayerView


func _init(simulation: Simulation, player_id: int, balance: Balance, map: SeaMap) -> void:
	_simulation = simulation
	_player_id = player_id
	_balance = balance
	_map = map


func play() -> void:
	_cached_view = null
	var view: PlayerView = _view()
	var is_merchant: bool = Faction.is_merchant(view.players[_player_id].faction)
	if not is_reckless:
		_upgrade(view)
		if _port_to_upgrade(_view()) == null:
			_build(_view())
	_assign_settlers()
	for ship: Ship in view.own_ships():
		if ship.is_protected or ship.founding_site_id != 0:
			continue
		if ship.is_raft:
			_play_raft(ship)
			continue
		_equip(ship)
		if is_merchant:
			_play_merchant(ship)
		else:
			_play_pirate(ship)


## Rejoint un port, puis paie dès que possible.
func _play_raft(ship: Ship) -> void:
	var ports: Array[Port] = _view().own_ports()
	if ports.is_empty():
		if not ship.has_destination:
			_found(ship)
	elif ModuleSystem.port_near(_balance, ship, ports) == null:
		if not ship.has_destination:
			_submit(MovementSystem.move_order([ship.id], _nearest_port(ship).position))
	elif not ship.is_rebuild_paid and (
		Cost.missing(ports, _balance.flagship_rebuild_cost).is_empty()
	):
		_submit(FlagshipSystem.rebuild_order(ship.id))


## Un module par niveau, une fois la flotte et les ports servis.
func _equip(ship: Ship) -> void:
	var view: PlayerView = _view()
	if is_reckless or view.has_fleet_room() or _port_to_upgrade(view) != null:
		return
	if ModuleSystem.port_near(_balance, ship, view.own_ports()) == null:
		return
	var faction: int = view.players[_player_id].faction
	if ship.ship_class == ShipClass.SMALL and ShipClassSystem.missing_experience(_balance, ship) == 0:
		if Cost.missing(view.own_ports(), _balance.class_cost).is_empty():
			_submit(ShipClassSystem.choose_order(
				ship.id, ShipClass.GALLEON if Faction.is_merchant(faction) else ShipClass.FRIGATE
			))
			return
	for module: int in ShipModule.open_choices(ship, faction):
		var cost: Dictionary[int, int] = Cost.for_faction(_balance.module_cost[module], faction)
		if Cost.missing(view.own_ports(), cost).is_empty():
			_submit(ModuleSystem.install_order(ship.id, module))
			return


func _play_merchant(ship: Ship) -> void:
	if ship.is_repair_ordered:
		return
	if ship.has_destination or ship.loading_port_id != 0:
		return
	if not ship.has_cargo and _repair(ship):
		return
	if ship.has_cargo:
		_submit(MovementSystem.move_order([ship.id], Vector2(_map.europe_edge_x(), ship.position.y)))
	elif is_reckless or not _found(ship):
		var loading: Order = _best_loading(ship)
		# Rien à exporter tant que tous les colons construisent.
		if loading != null:
			_submit(loading)


func _play_pirate(ship: Ship) -> void:
	if ship.boarding_target_id != 0:
		return
	if ship.is_repair_ordered or _repair(ship):
		return
	if ship.hull < _balance.max_hull_of(ship) * REPAIR_BELOW:
		if not ship.has_destination:
			_submit(MovementSystem.move_order([ship.id], _nearest_port(ship).position))
		return
	var prey: Ship = _nearest_prey(ship)
	if prey != null:
		_submit(BoardingSystem.board_order([ship.id], prey.id))
	elif not ship.has_destination and not _found(ship):
		var height: float = PATROL_HEIGHTS[_patrol_index % PATROL_HEIGHTS.size()]
		_patrol_index += 1
		_submit(MovementSystem.move_order([ship.id], Vector2(PATROL_X, height)))


## Vrai si le navire part se faire réparer. Sinon il est solide, ou rien ne paie.
func _repair(ship: Ship) -> bool:
	if ship.hull >= _balance.max_hull_of(ship) * REPAIR_BELOW:
		return false
	if not Cost.missing(_view().own_ports(), _balance.repair_cost).is_empty():
		return false
	return _submit(RepairSystem.repair_order([ship.id]))


## Le premier navire commandé peut faire passer un port à améliorer avant le suivant.
func _build(view: PlayerView) -> void:
	for port: Port in view.own_ports():
		if _port_to_upgrade(_view()) != null or not _missing().is_empty():
			return
		if not port.is_building() and _view().has_fleet_room():
			_submit(ConstructionSystem.build_order(port.id))


## Port à améliorer maintenant, ou null. Un port de niveau 2 passe avant un troisième
## navire : il loge des colons de plus. Le niveau 3 attend que la flotte soit pleine.
func _port_to_upgrade(view: PlayerView) -> Port:
	for port: Port in view.own_ports():
		var is_early: bool = port.level == 1 and view.fleet_places_used() >= 3
		if port.level >= LAST_PORT_LEVEL or not (is_early or not view.has_fleet_room()):
			continue
		if not UpgradeSystem.is_under_way(view.settlers_of(port.id), port.position):
			return port
	return null


func _upgrade(view: PlayerView) -> void:
	var port: Port = _port_to_upgrade(view)
	if port == null or not _missing().is_empty():
		return
	for unit: Settlers in view.settlers_of(port.id):
		if not unit.is_building():
			_submit(UpgradeSystem.port_order(unit.id))
			return


## Tant que la flotte a de la place, au moins une unité et au plus la moitié récoltent
## de quoi construire. Les autres travaillent pour l'exportation. Les pirates n'ont rien
## à exporter : toutes leurs unités construisent.
func _assign_settlers() -> void:
	var view: PlayerView = _view()
	var lacking: Dictionary[int, int] = {}
	if view.has_fleet_room() or _port_to_upgrade(view) != null:
		lacking = _missing()
	# Un seul nouveau chantier à la fois : le même bois ne paie pas deux fois.
	var can_open: bool = Cost.missing(view.own_ports(), _balance.opening_cost).is_empty()
	var is_merchant: bool = Faction.is_merchant(view.players[_player_id].faction)
	var units: Array = view.settlers.values().filter(
		func(unit: Settlers) -> bool: return unit.owner_id == _player_id
	)
	var most_builders: int = maxi(units.size() / 2, 1) if is_merchant else units.size()
	var builders: int = 0
	for unit: Settlers in units:
		if unit.is_building():
			continue
		var harvestable: Array[int] = view.ports[unit.port_id].harvestable
		var wanted: Array[int] = harvestable.filter(Goods.is_exportable)
		if builders < most_builders and not is_reckless:
			var needed: Array[int] = harvestable.filter(
				func(goods: int) -> bool: return lacking.has(goods)
			)
			# Le bois d'abord : il en faut le plus.
			needed.reverse()
			if not needed.is_empty():
				wanted = needed
				builders += 1
		if wanted.is_empty() or unit.goods in wanted:
			continue
		var goods: int = wanted[0]
		if OpeningSystem.is_wild(view.ports[unit.port_id], goods):
			if not can_open:
				goods = Goods.WOOD
			can_open = false
		if unit.goods != goods and goods in harvestable:
			var is_needed: bool = OpeningSystem.is_needed(
				view.ports[unit.port_id], view.settlers_of(unit.port_id), goods
			)
			_submit(
				OpeningSystem.open_order(unit.id, goods) if is_needed
				else HarvestSystem.assign_order(unit.id, goods)
			)


## Ce qui manque pour la prochaine dépense : un port à améliorer, sinon un navire.
func _missing() -> Dictionary[int, int]:
	var view: PlayerView = _view()
	var cost: Dictionary[int, int] = _balance.ship_cost
	var port: Port = _port_to_upgrade(view)
	if port != null:
		cost = _balance.upgrade_cost(Building.NONE, port.level)
	return Cost.missing(
		view.own_ports(), Cost.for_faction(cost, view.players[_player_id].faction)
	)


## Vrai si le navire part fonder un port.
func _found(ship: Ship) -> bool:
	var view: PlayerView = _view()
	var taken: Array[int] = []
	for other: Ship in view.own_ships():
		if other.founding_site_id != 0:
			taken.append(other.founding_site_id)
	var ports: int = view.own_ports().size() + taken.size()
	if not ship.has_explorer or ports >= view.players[_player_id].max_ports:
		return false
	var sites: Array[PortSite] = view.port_sites.values().filter(
		func(site: PortSite) -> bool: return not site.is_reserved() and site.id not in taken
	)
	var detour: Callable = func(site: PortSite) -> float:
		return ship.position.distance_to(site.position) + _map.europe_edge_x() - site.position.x
	sites.sort_custom(func(a: PortSite, b: PortSite) -> bool: return detour.call(a) < detour.call(b))
	for site: PortSite in sites:
		if _submit(FoundingSystem.found_order([ship.id], site.id)):
			return true
	return false


## Le chargement qui arriverait le plus tôt en Europe.
func _best_loading(ship: Ship) -> Order:
	var view: PlayerView = _view()
	var best: Order = null
	var best_time: float = INF
	for port: Port in view.own_ports():
		var sailing: float = ship.position.distance_to(port.position) / _balance.ship_speed
		var export: float = (_map.europe_edge_x() - port.position.x) / (
			_balance.ship_speed * _balance.loaded_speed_factor
		)
		for goods: int in port.offered_goods().filter(Goods.is_exportable):
			var time: float = maxf(_wait_for(view, port, goods), sailing) + export
			if time < best_time:
				best = LoadingSystem.load_order([ship.id], port.id, goods)
				best_time = time
	return best


## Temps estimé avant que ce port ait cette ressource pour un navire de plus.
func _wait_for(view: PlayerView, port: Port, goods: int) -> float:
	var missing: int = 1 - port.stock_of(goods)
	for other: Ship in view.own_ships():
		missing += int(other.loading_port_id == port.id and other.loading_goods == goods)
	if missing <= 0:
		return 0.0
	for unit: Settlers in view.settlers_of(port.id):
		if unit.goods == goods:
			return unit.time_left + (missing - 1) * _balance.harvest_time_at(unit.level)
	return INF


## L'ennemi visible le plus proche, hors de portée des ports qui le défendent.
func _nearest_prey(ship: Ship) -> Ship:
	var view: PlayerView = _view()
	var nearest: Ship = null
	for other: Ship in view.ships.values():
		if other.owner_id == _player_id or other.is_out_of_combat() or _is_defended(view, other):
			continue
		if nearest == null or (
			ship.position.distance_to(other.position) < ship.position.distance_to(nearest.position)
		):
			nearest = other
	return nearest


func _is_defended(view: PlayerView, ship: Ship) -> bool:
	for port: Port in view.ports.values():
		if port.owner_id == _player_id:
			continue
		if port.position.distance_to(ship.position) < _balance.port_cannon_range:
			return true
	return false


func _nearest_port(ship: Ship) -> Port:
	var ports: Array[Port] = _view().own_ports()
	ports.sort_custom(func(a: Port, b: Port) -> bool:
		return a.position.distance_to(ship.position) < b.position.distance_to(ship.position)
	)
	return ports[0]


func _submit(order: Order) -> bool:
	var refusal: String = _simulation.submit(_player_id, order)
	if not refusal.is_empty() and not refusal.contains(EXPECTED_REFUSAL):
		unexpected_refusals.append("%s : %s" % [order.type, refusal])
	_cached_view = null
	return refusal.is_empty()


func _view() -> PlayerView:
	if _cached_view == null:
		_cached_view = _simulation.view_for(_player_id)
	return _cached_view
