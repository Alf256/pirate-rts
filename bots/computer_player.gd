class_name ComputerPlayer
extends RefCounted
## Adversaire joué par l'ordinateur : l'hôte en ajoute dans le salon, et les tests jouent des
## parties entières avec lui. Comme un vrai joueur, il ne connaît que sa vue et la carte, et
## n'agit que par des ordres.

## Seul refus normal : le brouillard cache qu'un autre a réservé l'emplacement.
const EXPECTED_REFUSAL: String = "déjà réservé"
const REPAIR_BELOW: float = 0.4
## Voir `_need_of`.
const POWDER: int = 100
## Il n'a pas d'atelier, et les niveaux suivants demandent du rhum et de la toile.
const LAST_PORT_LEVEL: int = 3
const PATROL_X: float = 420.0
const PATROL_HEIGHTS: Array[float] = [-60.0, 200.0, 60.0, -200.0]
## Ses navires de guerre ne vont pas chercher les autres avant ce temps de partie.
const PEACE_TIME: float = 240.0
const WARSHIPS: Array[int] = [ShipClass.FRIGATE, ShipClass.SHIP_OF_THE_LINE]

const PLACES_AT_ONCE: float = 12.0


class SawmillSearch:
	extends RefCounted
	var port_id: int
	## Places à regarder, puis les arbres autour de celles qui conviennent.
	var places: PackedVector2Array
	var trees: Dictionary[Vector2, int] = {}
	## Les meilleures d'abord, une fois toutes les places regardées.
	var ranked: Array[Vector2] = []


## Un marchand imprudent exporte avec son seul navire et ne construit rien avant
## d'avoir perdu son navire amiral.
var is_reckless: bool = false
var unexpected_refusals: Array[String] = []

var _simulation: Simulation
var _player_id: int
var _balance: Balance
var _map: SeaMap
var _patrol_index: int = 0
## Décisions qui restent à prendre dans ce tour.
var _steps: Array[Callable] = []
## La recherche d'une place pour sa scierie, ou null. Elle s'étale sur plusieurs décisions, de
## `_budget` places chacune.
var _search: SawmillSearch
var _budget: float = PLACES_AT_ONCE
## Vue gardée jusqu'au prochain ordre : la copier coûte cher.
var _cached_view: PlayerView


func _init(simulation: Simulation, player_id: int, balance: Balance, map: SeaMap) -> void:
	_simulation = simulation
	_player_id = player_id
	_balance = balance
	_map = map


## Prend toutes ses décisions d'un coup.
func play() -> void:
	_budget = INF
	_cached_view = null
	while _decide():
		pass


## Prend une seule décision, pour ne jamais retenir l'image de l'hôte. Renvoie faux quand il a
## fait le tour de sa colonie et de ses navires.
func think() -> bool:
	_cached_view = null
	return _decide()


func _decide() -> bool:
	if _steps.is_empty():
		_steps.assign([_learn, _manage_colonies, _open_deposits])
		for ship: Ship in _view().own_ships():
			_steps.append(_command.bind(ship.id))
	var step: Callable = _steps.pop_front()
	step.call()
	if _search != null:
		# Il continue de chercher où poser sa scierie.
		_steps.push_front(_open_deposits)
	return not _steps.is_empty()


func _manage_colonies() -> void:
	var view: PlayerView = _view()
	if not _arms_cost(view).is_empty():
		_prepare_arms(view)
	elif not is_reckless:
		_upgrade(view)
		if _port_to_upgrade(_view()) == null:
			_build(_view())


func _command(ship_id: int) -> void:
	var view: PlayerView = _view()
	var ship: Ship = view.ships.get(ship_id)
	# Sur sa cale, un navire neuf n'obéit pas encore. Un autre a pu être coulé ou pris.
	if ship == null or ship.owner_id != _player_id or ship.is_trader or (
		ship.is_protected or ship.founding_site_id != 0 or ship.launching != null
	):
		return
	if ship.is_raft:
		_play_raft(ship)
		return
	_equip(ship)
	if _arm(ship):
		return
	if not Faction.is_merchant(view.players[_player_id].faction):
		_play_pirate(ship)
	elif _is_warship(ship):
		_play_warship(ship)
	else:
		_play_merchant(ship)


## Rejoint un port, puis paie dès que possible.
func _play_raft(ship: Ship) -> void:
	var ports: Array[Port] = _view().own_ports()
	if ports.is_empty():
		if not ship.has_destination:
			_found(ship)
	elif ModuleSystem.port_near(_balance, ship, ports) == null:
		if not ship.has_destination:
			_submit(MovementSystem.move_order([ship.id], _nearest_port(ship).position))
	elif not ship.is_rebuild_paid and Cost.missing(
		ModuleSystem.port_near(_balance, ship, ports), _balance.flagship_rebuild_cost
	).is_empty():
		_submit(FlagshipSystem.rebuild_order(ship.id))


## Ce qui empêche ce navire de tirer : une sorte de canon, `Ammo.ROUND_SHOT`, `POWDER`, ou
## `Ammo.NONE` s'il est prêt.
func _need_of(ship: Ship) -> int:
	if ship.gun_count() == 0:
		return GunType.of_faction(_view().players[_player_id].faction)[0]
	if ship.shot_count() == 0:
		return Ammo.ROUND_SHOT
	return POWDER if ship.powder == 0 else Ammo.NONE


## Ce que coûte la prochaine étape pour armer un navire : un chantier naval, puis un
## lot. La poudre se paie en l'embarquant. Vide s'il n'y a rien à payer.
func _arms_cost(view: PlayerView) -> Dictionary[int, int]:
	var faction: int = view.players[_player_id].faction
	if view.own_ports().is_empty():
		return {}
	var need: int = _next_need(view)
	if need == Ammo.NONE:
		return {}
	var yard: Port = _yard(view)
	if yard != null:
		if need == POWDER:
			return Cost.for_faction(MagazineSystem.powder_price(_balance, yard), faction)
		if not yard.forge_queue.is_empty() or yard.in_armory(need) > 0:
			return {}
		return Cost.for_faction(GunsmithSystem.batch_cost(_balance, need), faction)
	for port: Port in view.own_ports():
		if BuildingSystem.sites_for(view.worksites_of(port.id), Building.SHIPYARD) > 0:
			return {}
	return Cost.for_faction(_balance.building_cost(Building.SHIPYARD), faction)


func _next_need(view: PlayerView) -> int:
	for ship: Ship in view.own_ships():
		if _carries_guns(ship) and _need_of(ship) != Ammo.NONE:
			return _need_of(ship)
	return Ammo.NONE


## Les Pirates arment tout, sauf leurs baleiniers. Un marchand n'arme que ses navires de guerre,
## et seulement cale vide.
func _carries_guns(ship: Ship) -> bool:
	if ship.is_raft or ship.has_cargo or ship.ship_class == ShipClass.WHALER:
		return false
	return ship.ship_class in WARSHIPS or not Faction.is_merchant(_view().players[_player_id].faction)


func _prepare_arms(view: PlayerView) -> void:
	if not Cost.refusal(_balance, _arms_port(view), _arms_cost(view)).is_empty():
		return
	var yard: Port = _yard(view)
	if yard == null:
		_submit(BuildingSystem.build_order(_arms_port(view).id, Building.SHIPYARD, Vector2.ZERO))
	elif _next_need(view) != POWDER:
		_submit(GunsmithSystem.forge_order(yard.id, _next_need(view)))


## Vrai si ce navire attend ou va chercher de quoi tirer.
func _arm(ship: Ship) -> bool:
	var view: PlayerView = _view()
	var yard: Port = _yard(view)
	var need: int = _need_of(ship)
	if need == Ammo.NONE or yard == null or not _carries_guns(ship):
		return false
	if GunsmithSystem.yard_near(_balance, ship, view.own_ports()) == null:
		if not ship.has_destination:
			_submit(MovementSystem.move_order([ship.id], yard.position))
	elif need == POWDER:
		if MagazineSystem.powder_refusal(_balance, ship, view.own_ports()).is_empty():
			_submit(MagazineSystem.powder_order(ship.id))
	elif yard.in_armory(need) > 0:
		_submit(
			MagazineSystem.load_order(ship.id, need, true) if need == Ammo.ROUND_SHOT
			else GunsmithSystem.mount_order(ship.id, need, true)
		)
	return true


## La colonie qui arme les navires : celle du chantier naval, ou la première.
func _arms_port(view: PlayerView) -> Port:
	var yard: Port = _yard(view)
	return view.own_ports()[0] if yard == null else yard


func _yard(view: PlayerView) -> Port:
	for port: Port in view.own_ports():
		if port.has_building(Building.SHIPYARD):
			return port
	return null


## Un module par niveau, une fois la flotte et les ports servis.
func _equip(ship: Ship) -> void:
	var view: PlayerView = _view()
	if is_reckless or view.has_fleet_room() or _port_to_upgrade(view) != null:
		return
	var port: Port = ModuleSystem.port_near(_balance, ship, view.own_ports())
	if port == null:
		return
	var faction: int = view.players[_player_id].faction
	if ship.ship_class == ShipClass.SMALL and ShipClassSystem.missing_experience(_balance, ship) == 0:
		if Cost.missing(port, _balance.class_cost).is_empty():
			_submit(ShipClassSystem.choose_order(
				ship.id, ShipClass.GALLEON if _wants_galleon(view, faction) else ShipClass.FRIGATE
			))
			return
	for module: int in ShipModule.open_choices(ship, faction):
		var cost: Dictionary[int, int] = Cost.for_faction(_balance.module_cost[module], faction)
		if Cost.missing(port, cost).is_empty():
			_submit(ModuleSystem.install_order(ship.id, module))
			return


## Un marchand garde une frégate pour deux galions.
func _wants_galleon(view: PlayerView, faction: int) -> bool:
	if not Faction.is_merchant(faction):
		return false
	var classes: Array = view.own_ships().map(func(ship: Ship) -> int: return ship.ship_class)
	return classes.count(ShipClass.GALLEON) < 2 * (1 + classes.count(ShipClass.FRIGATE))


## Choisit une spécialité de son camp, puis achète ses compétences dès qu'il a les points.
func _learn() -> void:
	var player: Player = _view().players[_player_id]
	if player.specialty == Skill.Specialty.NONE:
		_submit(SkillSystem.specialty_order(
			Skill.SPECIALTIES[player.faction][_player_id % Skill.SPECIALTIES[player.faction].size()]
		))
		return
	for skill: Skill in Balance.skill_list.values():
		if SkillSystem.learn_refusal(_balance, player, skill).is_empty():
			_submit(SkillSystem.learn_order(skill))
			return


func _play_merchant(ship: Ship) -> void:
	if ship.is_repair_ordered:
		return
	if ship.has_destination or ship.loading_port_id != 0:
		return
	if not ship.has_cargo and _repair(ship):
		return
	if not is_reckless and _supply(ship):
		return
	if ship.has_cargo:
		_submit(MovementSystem.move_order([ship.id], Vector2(_map.europe_edge_x(), ship.position.y)))
	elif is_reckless or not _found(ship):
		var loading: Order = _best_loading(ship)
		# Rien à exporter tant qu'aucune exploitation n'est bâtie.
		if loading != null:
			_submit(loading)


## Une frégate ou un vaisseau de ligne qui a de quoi tirer. Sans canons, il commerce.
func _is_warship(ship: Ship) -> bool:
	return ship.ship_class in WARSHIPS and ship.is_armed() and not ship.has_cargo


## Attaque l'ennemi le plus proche, sinon croise devant les ports de départ des autres.
func _play_warship(ship: Ship) -> void:
	if ship.is_repair_ordered or _repair(ship):
		return
	if ship.hull < _balance.max_hull_of(ship) * REPAIR_BELOW:
		if not ship.has_destination or ship.attack_target_id != 0:
			_submit(MovementSystem.move_order([ship.id], _nearest_port(ship).position))
		return
	var prey: Ship = _nearest_prey(ship)
	if prey != null:
		if ship.attack_target_id != prey.id:
			_submit(AttackSystem.attack_order([ship.id], prey.id))
	elif not ship.has_destination and _view().time > PEACE_TIME:
		var home: Vector2 = _nearest_port(ship).position
		var goals: Array[Vector2] = _map.start_positions.filter(
			func(place: Vector2) -> bool: return place.distance_to(home) > _balance.port_cannon_range * 2.0
		)
		if not goals.is_empty():
			_patrol_index += 1
			_submit(MovementSystem.move_order([ship.id], goals[_patrol_index % goals.size()]))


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


## Porte de quoi bâtir une scierie à une colonie qui n'en a pas : rien d'autre ne lui donne
## de bois. Vrai si le navire s'en occupe.
func _supply(ship: Ship) -> bool:
	var view: PlayerView = _view()
	var needed: int = _balance.sawmill_cost[Goods.WOOD]
	var dry: Port = null
	var source: Port = null
	for port: Port in view.own_ports():
		if _has_sawmill(view, port):
			if port.stock_of(Goods.WOOD) >= needed:
				source = port
		elif port.stock_of(Goods.WOOD) < needed and not port.is_keeping_wood:
			dry = port
	var is_loaded: bool = ship.hold.count(Goods.WOOD) >= needed
	if dry == null or (not is_loaded and (ship.has_cargo or source == null)):
		return false
	for other: Ship in view.own_ships():
		if other.id != ship.id and (other.exchange_port_id != 0 or Goods.WOOD in other.hold):
			return false
	var goal: Port = dry if is_loaded else source
	if not ExchangeSystem.is_docked(_balance, ship, goal):
		return _submit(ExchangeSystem.dock_order([ship.id], goal.id))
	if is_loaded:
		return _submit(ExchangeSystem.drop_order(ship.id, goal.id, Goods.WOOD, true))
	return _submit(ExchangeSystem.take_order(ship.id, goal.id, Goods.WOOD, true))


func _has_sawmill(view: PlayerView, port: Port) -> bool:
	return port.has_building(Building.SAWMILL) or (
		BuildingSystem.sites_for(view.worksites_of(port.id), Building.SAWMILL) > 0
	)


## Vrai si le navire part se faire réparer. Sinon il est solide, ou rien ne paie.
func _repair(ship: Ship) -> bool:
	if ship.hull >= _balance.max_hull_of(ship) * REPAIR_BELOW:
		return false
	if not Cost.missing(_nearest_port(ship), _balance.repair_cost).is_empty():
		return false
	return _submit(RepairSystem.repair_order([ship.id]))


## Le premier navire commandé peut faire passer un port à améliorer avant le suivant.
func _build(view: PlayerView) -> void:
	for port: Port in view.own_ports():
		if _port_to_upgrade(_view()) != null:
			return
		if _missing(port).is_empty() and not port.is_building() and _view().has_fleet_room():
			_submit(ConstructionSystem.build_order(port.id))


## Port à améliorer maintenant, ou null. Un port de niveau 2 passe avant un troisième
## navire : il a des charrettes de plus. Le niveau 3 attend que la flotte soit pleine.
func _port_to_upgrade(view: PlayerView) -> Port:
	for port: Port in view.own_ports():
		var is_early: bool = port.level == 1 and view.fleet_places_used() >= 3
		if port.level >= LAST_PORT_LEVEL or not (is_early or not view.has_fleet_room()):
			continue
		if not WorksiteSystem.is_under_way(view.worksites_of(port.id), port.position):
			return port
	return null


func _upgrade(view: PlayerView) -> void:
	var port: Port = _port_to_upgrade(view)
	if port == null or not _missing(port).is_empty():
		return
	_submit(UpgradeSystem.port_order(port.id))


## Bâtit les exploitations une à une : d'abord ce qui manque pour la prochaine dépense, puis
## ce qui s'exporte. Elles travaillent ensuite seules.
func _open_deposits() -> void:
	var view: PlayerView = _view()
	for port: Port in view.own_ports():
		if port.is_keeping_wood or (
			not _has_sawmill(view, port) and Cost.missing(port, _balance.sawmill_cost).is_empty()
		):
			if _build_sawmill(view, port) or port.is_keeping_wood:
				return
	for port: Port in view.own_ports():
		if not Cost.missing(port, _balance.opening_cost).is_empty():
			continue
		var lacking: Dictionary[int, int] = {}
		if not is_reckless:
			lacking = _missing(port)
		var sites: Array[Worksite] = view.worksites_of(port.id)
		var wild: Array[int] = port.harvestable.filter(
			func(goods: int) -> bool: return OpeningSystem.is_needed(port, sites, goods)
		)
		var needed: Array[int] = wild.filter(
			func(goods: int) -> bool: return lacking.has(goods)
		)
		var wanted: Array[int] = needed + wild.filter(Goods.is_exportable)
		if not wanted.is_empty():
			_submit(OpeningSystem.open_order(port.id, wanted[0]))
			return


## La première scierie passe avant tout : son bois est gardé. Comme un vrai joueur, il la pose
## là où elle a le plus d'arbres : ceux tout près d'elle ne repoussent pas.
func _build_sawmill(view: PlayerView, port: Port) -> bool:
	if _search == null or _search.port_id != port.id:
		_search = SawmillSearch.new()
		_search.port_id = port.id
		_search.places = BuildingGround.places_around(
			port.position, _balance.building_reach(Building.SAWMILL)
		)
	var left: float = _budget
	var taken: PackedVector2Array = BuildingGround.taken_by(_map, port, view.worksites_of(port.id))
	while not _search.places.is_empty():
		if left <= 0.0:
			return true
		left -= 1.0
		var place: Vector2 = _search.places[-1]
		_search.places.remove_at(_search.places.size() - 1)
		if BuildingGround.rejection_for(
			_balance, _map, _simulation._state.felled, port.position, taken,
			Building.SAWMILL, place
		).is_empty():
			var trees: int = Sawmill.trees_around(
				_balance, _map, _simulation._state.felled, place
			).size()
			if trees > 0:
				_search.trees[place] = trees
		if _search.places.is_empty():
			var trees: Dictionary[Vector2, int] = _search.trees
			_search.ranked = trees.keys()
			_search.ranked.sort_custom(
				func(a: Vector2, b: Vector2) -> bool: return trees[a] > trees[b]
			)
			left = minf(left, 1.0)
	while not _search.ranked.is_empty():
		if left <= 0.0:
			return true
		left -= _budget if _budget < INF else 0.0
		var place: Vector2 = _search.ranked.pop_front()
		# Une charrette doit pouvoir y venir.
		if RoadSystem.can_reach(
			_simulation._state, _simulation._state.ports[port.id], Building.SAWMILL, place, 0
		):
			_search = null
			return _submit(BuildingSystem.build_order(port.id, Building.SAWMILL, place))
	_search = null
	return false


## Ce qui manque à cette colonie pour sa prochaine dépense : armer un navire, son amélioration,
## sinon un navire.
func _missing(port: Port) -> Dictionary[int, int]:
	var view: PlayerView = _view()
	var cost: Dictionary[int, int] = _balance.ship_cost
	if port == _port_to_upgrade(view):
		cost = _balance.upgrade_cost(Building.NONE, port.level)
	var arms: Dictionary[int, int] = _arms_cost(view)
	if not arms.is_empty() and port.id == _arms_port(view).id:
		cost = arms
	return Cost.missing(port, Cost.for_faction(cost, view.players[_player_id].faction))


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
	if goods not in port.opened:
		return INF
	return missing * _balance.harvest_time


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
		if port.owner_id == _player_id or port.cannons(_balance) == 0:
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
