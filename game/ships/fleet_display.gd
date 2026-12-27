class_name FleetDisplay
extends Node3D
## Affiche les navires de la vue reçue, ni plus ni moins.

const SHIP_SCENE: PackedScene = preload("res://game/ships/ship_node.tscn")

var _nodes: Dictionary[int, ShipNode] = {}
## Camp et forme montrés par chaque navire : propriétaire, radeau ou non, puis classe.
var _looks: Dictionary[int, Array] = {}
## Cale de chaque navire en train d'être mis à l'eau.
var _launches: Dictionary[int, LaunchEffect] = {}
var _clock := ViewClock.new()


func _process(delta: float) -> void:
	_clock.advance(delta)
	for node: ShipNode in _nodes.values():
		node.show_at(_clock.now)
	for ship_id: int in _launches:
		var node: ShipNode = _nodes[ship_id]
		if node.is_afloat():
			_launches[ship_id].splash(MapSpace.to_map(node.position), -node.rotation.y)


func show_view(view: PlayerView) -> void:
	_clock.receive(view.time)
	var balance: Balance = view.balance()
	for ship_id: int in _nodes.keys():
		if not view.ships.has(ship_id):
			_nodes[ship_id].queue_free()
			_nodes.erase(ship_id)
			_looks.erase(ship_id)
	for ship_id: int in _launches.keys():
		if not view.ships.has(ship_id) or view.ships[ship_id].launching == null:
			_launches[ship_id].queue_free()
			_launches.erase(ship_id)
	for ship: Ship in view.ships.values():
		if not _nodes.has(ship.id):
			var node: ShipNode = SHIP_SCENE.instantiate()
			add_child(node)
			_nodes[ship.id] = node
			node.add_sample(view.time, ship)
			node.show_at(view.time)
		else:
			_nodes[ship.id].add_sample(view.time, ship)
		_nodes[ship.id].show_name(ship.ship_name)
		_nodes[ship.id].show_hull(
			0.0 if ship.is_raft else ship.hull / balance.max_hull_of(ship)
		)
		_nodes[ship.id].show_level(
			ship.level, ShipClass.NONE if ship.is_trader else ship.ship_class
		)
		_nodes[ship.id].show_boarding(ship.boarding_progress)
		_nodes[ship.id].show_repair(ship.is_repairing)
		_nodes[ship.id].show_rescue(ship)
		_nodes[ship.id].show_hold(ship.hold)
		_nodes[ship.id].show_flensing(ship.flensing)
		_nodes[ship.id].show_anchor(ship.anchor)
		var soldiers: Soldiers = view.soldiers_aboard(ship.id)
		_nodes[ship.id].show_soldiers("" if soldiers == null else Soldiers.describe(
			soldiers.count, soldiers.faction, soldiers.weapon
		))
		_nodes[ship.id].show_explorer(ship.has_explorer)
		var faction: int = view.faction_of(ship.owner_id)
		if _looks.get(ship.id) != [ship.owner_id, ship.is_raft, ship.ship_class]:
			_looks[ship.id] = [ship.owner_id, ship.is_raft, ship.ship_class]
			if ship.is_raft:
				_nodes[ship.id].set_raft_look()
			else:
				_nodes[ship.id].set_look(ship.type, faction, ship.ship_class)
		_nodes[ship.id].show_flagship(ship, faction)
		_nodes[ship.id].show_modules(ship.modules)
		_nodes[ship.id].show_net(ship.net_progress > 0.0)
		_nodes[ship.id].show_guns(balance.broadside_of(ship))
		if ship.launching != null and not _launches.has(ship.id):
			_launches[ship.id] = LaunchEffect.create(
				ship.launching, ship.type, faction, ship.ship_class
			)
			add_child(_launches[ship.id])
		_nodes[ship.id].show_gale(StormWind.strength_at(view.storms.values(), ship.position))


func show_event(event: MatchEvent) -> void:
	if event.type != BroadsideSystem.FIRED:
		return
	var node: ShipNode = node_for(event.data["ship_id"] as int)
	if node != null:
		node.show_broadside(event.data["flank"] as Vector2, event.data["count"] as int)


## Bouches des canons que ce navire tire de ce côté. Vide s'il n'est pas affiché.
func muzzles(ship_id: int, direction: Vector2, count: int) -> PackedVector3Array:
	var node: ShipNode = node_for(ship_id)
	return PackedVector3Array() if node == null else node.muzzles(direction, count)


func node_for(ship_id: int) -> ShipNode:
	return _nodes.get(ship_id)
