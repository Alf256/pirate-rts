class_name FishingDisplay
extends Node3D
## Bancs de poissons que le joueur voit, et filets des barques. Un banc en surface saute hors
## de l'eau ; au fond, il ne se voit plus. Autour du banc que suit une barque sélectionnée,
## deux cercles bordent la bonne distance.

const RING_HEIGHT: float = 0.4
const RING_WIDTH: float = 0.3
## Entre deux vues de l'hôte, le filet et le banc glissent à cette vitesse.
const EASE: float = 6.0

var _fleet: FleetDisplay
var _view: PlayerView
var _selected: Array[int] = []
var _shoals: Dictionary[int, Shoal] = {}
var _rings: Dictionary[int, Node3D] = {}
## Filets à l'eau, par barque, et part du lancer déjà montrée.
var _nets: Dictionary[int, FishingNet] = {}
var _shares: Dictionary[int, float] = {}


func setup(fleet: FleetDisplay) -> void:
	_fleet = fleet


func set_selected(ship_ids: Array[int]) -> void:
	_selected = ship_ids
	if _view != null:
		_show_rings()


func show_view(view: PlayerView) -> void:
	_view = view
	for id: int in _shoals.keys():
		if not view.shoals.has(id):
			_shoals[id].queue_free()
			_shoals.erase(id)
	for shoal: FishShoal in view.shoals.values():
		if not _shoals.has(shoal.id):
			var fish := Shoal.new()
			fish.position = MapSpace.to_scene(shoal.position)
			fish.scale = Vector3.ONE * ModelScale.FISH
			add_child(fish)
			fish.swim(shoal.id * 7.3, shoal.id)
			_shoals[shoal.id] = fish
		_shoals[shoal.id].visible = not shoal.is_under
	for id: int in _nets.keys():
		if not view.ships.has(id) or view.ships[id].net_progress <= 0.0:
			_nets[id].queue_free()
			_nets.erase(id)
			_shares.erase(id)
	for ship: Ship in view.ships.values():
		if ship.net_progress > 0.0 and not _nets.has(ship.id):
			_nets[ship.id] = FishingNet.new()
			_shares[ship.id] = ship.net_progress
			add_child(_nets[ship.id])
	_show_rings()
	_process(0.0)


## Banc affiché, ou null.
func node_for(shoal_id: int) -> Shoal:
	return _shoals.get(shoal_id)


func net_of(ship_id: int) -> FishingNet:
	return _nets.get(ship_id)


func _process(delta: float) -> void:
	if _view == null:
		return
	var pace: float = 1.0 - exp(-EASE * delta)
	for id: int in _shoals:
		var place: Vector3 = MapSpace.to_scene(_view.shoals[id].position)
		_shoals[id].position = _shoals[id].position.lerp(place, pace)
	for id: int in _rings:
		_rings[id].position = _shoals[id].position + Vector3.UP * RING_HEIGHT
	for id: int in _nets:
		var ship: Ship = _view.ships[id]
		_shares[id] = maxf(_shares[id] + delta / _view.balance().net_time, ship.net_progress)
		var boat: ShipNode = _fleet.node_for(id)
		_nets[id].follow(
			MapSpace.to_scene(ship.position) if boat == null else boat.position,
			MapSpace.to_scene(ship.net_place), minf(_shares[id], 1.0)
		)


## Seulement tant que le joueur peut encore choisir le moment.
func _show_rings() -> void:
	var boats: Dictionary[int, Ship] = {}
	for ship_id: int in _selected:
		var ship: Ship = _view.ships.get(ship_id)
		if ship != null and ship.owner_id == _view.player_id and (
			_shoals.has(ship.shoal_id) and ship.net_progress <= 0.0
		):
			boats[ship.shoal_id] = ship
	for id: int in _rings.keys():
		if not boats.has(id):
			_rings[id].queue_free()
			_rings.erase(id)
	var balance: Balance = _view.balance()
	for id: int in boats:
		if not _rings.has(id):
			_rings[id] = Node3D.new()
			for radius: float in [balance.net_good_min, balance.net_good_max]:
				var ring := RangeRing.new()
				ring.show_range(radius, WhaleboatDisplay.BAD_COLOR, RING_WIDTH)
				_rings[id].add_child(ring)
			add_child(_rings[id])
		var is_good: bool = balance.is_good_net_distance(boats[id], _view.shoals[id]) and (
			not _view.shoals[id].is_under
		)
		for ring: RangeRing in _rings[id].get_children():
			((ring.mesh as TorusMesh).material as StandardMaterial3D).albedo_color = (
				WhaleboatDisplay.GOOD_COLOR if is_good else WhaleboatDisplay.BAD_COLOR
			)
