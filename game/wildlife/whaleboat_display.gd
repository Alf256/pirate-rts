class_name WhaleboatDisplay
extends Node3D
## Baleinières qui rament vers une baleine, lancent leur harpon, puis rentrent ou chavirent ;
## ou qui vont aborder un navire.
## Autour de la baleine que traque un baleinier sélectionné, deux cercles bordent la bonne
## distance.

const GOOD_COLOR: Color = Color(0.45, 1.0, 0.55, 0.75)
const BAD_COLOR: Color = Color(1.0, 0.86, 0.45, 0.35)
const RING_HEIGHT: float = 0.4
## Elles s'arrêtent à cette distance de la baleine, et partent de celle-ci du navire.
const STRIKE_DISTANCE: float = 5.0
const BOARD_DISTANCE: float = 2.0
## Le long du navire abordé.
const ALONGSIDE_DISTANCE: float = 3.0
## Écart entre deux baleinières.
const SPACING: float = 2.6
const BACK_HEIGHT: float = 0.3
## Vitesse du retour, en unités par seconde.
const RETURN_SPEED: float = 7.0


## Les deux bords de la bonne distance.
class GoodDistance:
	extends Node3D
	var is_good: bool = false

	var _rings: Array[RangeRing] = []

	func _init(balance: Balance) -> void:
		for radius: float in [balance.harpoon_good_min, balance.harpoon_good_max]:
			var ring := RangeRing.new()
			ring.show_range(radius, BAD_COLOR, 0.35)
			add_child(ring)
			_rings.append(ring)

	func show_good(is_now_good: bool) -> void:
		is_good = is_now_good
		for ring: RangeRing in _rings:
			((ring.mesh as TorusMesh).material as StandardMaterial3D).albedo_color = (
				GOOD_COLOR if is_good else BAD_COLOR
			)


## Baleinières d'un même lâcher.
class Trip:
	extends RefCounted
	## Baleine chassée ou, pour un abordage, navire qui les a envoyées.
	var key: int
	var ship_id: int
	## Navire à aborder, ou 0 pour une chasse.
	var target_id: int = 0
	var boats: Array[Whaleboat] = []
	## Part du chemin faite, de 0 à 1.
	var share: float = 0.0
	var has_thrown: bool = false


## Une baleinière retournée, et ce qu'il lui reste avant d'être repêchée.
class Capsized:
	extends RefCounted
	var boat: Whaleboat
	var time_left: float


var _fleet: FleetDisplay
var _whales: WhaleDisplay
var _view: PlayerView
var _balance := Balance.new()
var _selected: Array[int] = []
## Par baleine, ou par baleinier pour un abordage : les baleines ont un numéro négatif.
var _trips: Dictionary[int, Trip] = {}
var _distances: Dictionary[int, GoodDistance] = {}
var _capsized: Array[Capsized] = []
## Lâchers terminés, dont les baleinières rejoignent leur navire.
var _returning: Array[Trip] = []


func setup(fleet: FleetDisplay, whales: WhaleDisplay) -> void:
	_fleet = fleet
	_whales = whales


func set_selected(ship_ids: Array[int]) -> void:
	_selected = ship_ids
	if _view != null:
		_show_distances()


func show_view(view: PlayerView) -> void:
	_view = view
	_balance = view.balance()
	_show_distances()
	for id: int in _trips.keys():
		if not _is_on(_trips[id]):
			_bring_home(id)
	for whale: Whale in view.whales.values():
		if whale.hunter_id == 0 or not view.ships.has(whale.hunter_id):
			continue
		if not _trips.has(whale.id):
			_trips[whale.id] = _send(whale.id, whale.hunter_id, whale.boats)
		_trips[whale.id].share = maxf(_trips[whale.id].share, whale.progress)
	for ship: Ship in view.ships.values():
		if ship.boats_out == 0 or not view.ships.has(ship.boats_target_id):
			continue
		if not _trips.has(ship.id):
			_trips[ship.id] = _send(ship.id, ship.id, ship.boats_out)
			_trips[ship.id].target_id = ship.boats_target_id
		_trips[ship.id].share = maxf(_trips[ship.id].share, ship.boats_share)


func _is_on(trip: Trip) -> bool:
	if trip.target_id == 0:
		return _view.whales.has(trip.key) and _view.whales[trip.key].hunter_id == trip.ship_id
	var ship: Ship = _view.ships.get(trip.ship_id)
	return ship != null and ship.boats_target_id == trip.target_id and (
		_view.ships.has(trip.target_id)
	)


func show_event(event: MatchEvent) -> void:
	if event.type not in [WhalingSystem.CAPSIZED, BoardingSystem.REPELLED] or _view == null:
		return
	var key: int = event.data[
		"whale_id" if event.type == WhalingSystem.CAPSIZED else "ship_id"
	]
	var wreck := Capsized.new()
	wreck.boat = _take_boat(key)
	if wreck.boat == null:
		wreck.boat = Whaleboat.create(_view.faction_of(event.data["owner_id"] as int))
		wreck.boat.position = MapSpace.to_scene(event.data["position"] as Vector2)
		add_child(wreck.boat)
	wreck.boat.capsize()
	wreck.time_left = _balance.whaleboat_recovery_time
	_capsized.append(wreck)


func _process(delta: float) -> void:
	for whale_id: int in _distances:
		var node: WhaleNode = _whales.node_for(whale_id)
		if node != null:
			_distances[whale_id].position = (
				MapSpace.to_scene(MapSpace.to_map(node.position)) + Vector3.UP * RING_HEIGHT
			)
	for trip: Trip in _trips.values():
		var target: Node3D = _whales.node_for(trip.key)
		if trip.target_id != 0:
			target = _fleet.node_for(trip.target_id)
		_row(trip, target, delta)
	for trip: Trip in _returning.duplicate():
		_row_home(trip, delta)
	for wreck: Capsized in _capsized.duplicate():
		wreck.time_left -= delta
		if wreck.time_left <= 0.0:
			wreck.boat.queue_free()
			_capsized.erase(wreck)


## Seulement tant que le joueur peut encore choisir le moment.
func _show_distances() -> void:
	var hunters: Dictionary[int, Ship] = {}
	for ship_id: int in _selected:
		var ship: Ship = _view.ships.get(ship_id)
		if ship == null or ship.owner_id != _view.player_id:
			continue
		var whale: Whale = _view.whales.get(ship.hunt_target_id)
		if whale != null and whale.hunter_id == 0:
			hunters[whale.id] = ship
	for whale_id: int in _distances.keys():
		if not hunters.has(whale_id):
			_distances[whale_id].queue_free()
			_distances.erase(whale_id)
	for whale_id: int in hunters:
		if not _distances.has(whale_id):
			_distances[whale_id] = GoodDistance.new(_balance)
			add_child(_distances[whale_id])
		var whale: Whale = _view.whales[whale_id]
		_distances[whale_id].show_good(
			_balance.is_good_harpoon_distance(hunters[whale_id], whale)
			and WhalingSystem.launch_refusal(_balance, hunters[whale_id], whale).is_empty()
		)


func _send(key: int, ship_id: int, count: int) -> Trip:
	var trip := Trip.new()
	trip.key = key
	trip.ship_id = ship_id
	var ship: Ship = _view.ships[ship_id]
	for _index: int in count:
		var boat: Whaleboat = Whaleboat.create(_view.faction_of(ship.owner_id))
		boat.position = MapSpace.to_scene(ship.position)
		add_child(boat)
		trip.boats.append(boat)
	return trip


func _row(trip: Trip, target: Node3D, delta: float) -> void:
	var ship: ShipNode = _fleet.node_for(trip.ship_id)
	if ship == null or target == null:
		return
	trip.share = minf(trip.share + delta / _balance.whaleboat_time, 1.0)
	var from: Vector2 = MapSpace.to_map(ship.position)
	var to: Vector2 = MapSpace.to_map(target.position)
	var way: Vector2 = from.direction_to(to)
	var start: Vector2 = from + way * BOARD_DISTANCE
	var is_boarding: bool = trip.target_id != 0
	var end: Vector2 = to - way * (ALONGSIDE_DISTANCE if is_boarding else STRIKE_DISTANCE)
	# Elles sont arrivées quand le harpon part, et il touche à la fin du chemin.
	var throw_share: float = 1.0
	if not is_boarding:
		throw_share -= Whaleboat.FLIGHT_TIME / _balance.whaleboat_time
	var place: Vector2 = start.lerp(end, minf(trip.share / throw_share, 1.0))
	var back: Vector3 = MapSpace.to_scene(to) + Vector3.UP * BACK_HEIGHT
	for index: int in trip.boats.size():
		var boat: Whaleboat = trip.boats[index]
		var aside: float = (index - (trip.boats.size() - 1) / 2.0) * SPACING
		boat.position = MapSpace.to_scene(place + way.orthogonal() * aside)
		boat.rotation.y = MapSpace.to_yaw(way.angle())
		if is_boarding:
			boat.is_rowing = trip.share < 1.0
		elif trip.share < throw_share:
			boat.aim()
		elif not trip.has_thrown:
			boat.is_rowing = false
			boat.throw_at(back)
		else:
			boat.follow(back)
	trip.has_thrown = trip.share >= throw_share


func _bring_home(key: int) -> void:
	var trip: Trip = _trips[key]
	_trips.erase(key)
	for boat: Whaleboat in trip.boats:
		boat.let_go()
		boat.is_rowing = true
	_returning.append(trip)


func _row_home(trip: Trip, delta: float) -> void:
	var ship: ShipNode = _fleet.node_for(trip.ship_id)
	for boat: Whaleboat in trip.boats.duplicate():
		var from: Vector2 = MapSpace.to_map(boat.position)
		var to: Vector2 = from if ship == null else MapSpace.to_map(ship.position)
		if from.distance_to(to) <= BOARD_DISTANCE:
			boat.queue_free()
			trip.boats.erase(boat)
			continue
		boat.position = MapSpace.to_scene(from.move_toward(to, RETURN_SPEED * delta))
		boat.rotation.y = MapSpace.to_yaw(from.angle_to_point(to))
	if trip.boats.is_empty():
		_returning.erase(trip)


## Une baleinière de ce lâcher, en route ou sur le retour, ou null.
func _take_boat(key: int) -> Whaleboat:
	for trip: Trip in _trips.values() + _returning:
		if trip.key == key and not trip.boats.is_empty():
			var boat: Whaleboat = trip.boats.pop_back()
			return boat
	return null
