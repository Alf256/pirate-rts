class_name RoadDisplay
extends Node3D
## Affiche les routes des ports et les charrettes de la vue reçue.

## Une route passe maintenant ici.
signal ground_taken(center: Vector2, radius: float)

const CLEARING: float = 1.1

var _ground: Callable
## Par port : sa chaussée, les routes qu'elle montre et le camp qui l'a pavée.
var _surfaces: Dictionary[int, Node3D] = {}
var _roads: Dictionary[int, Array] = {}
var _networks: Dictionary[int, RoadNetwork] = {}
var _pavers: Dictionary[int, int] = {}
var _carts: Dictionary[int, Carrier] = {}


## `ground` donne la hauteur du sol en un point de la carte.
func setup(ground: Callable) -> void:
	_ground = ground


func show_view(view: PlayerView) -> void:
	for port: Port in view.ports.values():
		if _roads.get(port.id, []) != port.roads or _pavers.get(port.id) != port.owner_id:
			_lay(port, view)
	for cart_id: int in _carts.keys():
		if not (
			view.porters.has(cart_id) or view.farm_carts.has(cart_id)
			or view.site_carts.has(cart_id)
		):
			_carts[cart_id].queue_free()
			_carts.erase(cart_id)
	for porters: Porters in view.porters.values():
		_show_cart(porters, view, not porters.is_outside())
	for cart: FarmCart in view.farm_carts.values():
		# Pendant qu'on la charge, elle attend devant l'exploitation. La nuit, elle est au dépôt.
		_show_cart(cart, view, cart.is_resting or not cart.has_road)
	for cart: SiteCart in view.site_carts.values():
		_show_cart(cart, view, not cart.is_outside())


## Le sol vient de changer ici : les routes qui y passent seront refaites à la prochaine vue.
func forget_around(center: Vector2, radius: float) -> void:
	for port_id: int in _roads:
		for road: PackedVector2Array in _roads[port_id]:
			if _passes_by(road, center, radius):
				_pavers.erase(port_id)
				break


static func _passes_by(road: PackedVector2Array, center: Vector2, radius: float) -> bool:
	for index: int in range(1, road.size()):
		var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(
			center, road[index - 1], road[index]
		)
		if nearest.distance_to(center) < radius:
			return true
	return false


func _lay(port: Port, view: PlayerView) -> void:
	if _surfaces.has(port.id):
		_surfaces[port.id].queue_free()
		_surfaces.erase(port.id)
		_networks.erase(port.id)
	_roads[port.id] = port.roads
	_pavers[port.id] = port.owner_id
	if port.roads.is_empty():
		return
	var faction: int = view.players[port.owner_id].faction
	var network := RoadNetwork.new(port.roads, faction)
	var surface: Node3D = RoadMesh.build(network, _ground)
	var walls: PackedVector3Array = _walls_of(port, view.balance())
	if faction == Faction.ISLANDER:
		var trailside := Trailside.new()
		surface.add_child(trailside)
		trailside.dress(network, _ground, walls)
	else:
		var side := Roadside.new()
		surface.add_child(side)
		side.dress(network, _ground, walls, faction)
	_surfaces[port.id] = surface
	_networks[port.id] = network
	add_child(surface)
	for branch: PackedVector2Array in network.branches:
		for point: Vector2 in RoadNetwork.spread(branch, CLEARING):
			ground_taken.emit(point, CLEARING)


## Le quai et les bâtiments, où rien ne se pose : x et y, puis le rayon.
static func _walls_of(port: Port, balance: Balance) -> PackedVector3Array:
	var walls: PackedVector3Array = [Vector3(
		port.position.x, port.position.y, balance.port_radius * Doorway.QUAY
	)]
	for index: int in port.buildings.size():
		var place: Vector2 = port.building_places[index]
		walls.append(Vector3(place.x, place.y, Doorway.wall_of(port.buildings[index], balance)))
	return walls


func _show_cart(cart: Cart, view: PlayerView, is_home: bool) -> void:
	if not _carts.has(cart.id):
		var node: Carrier = Carrier.create(view.players[cart.owner_id].faction)
		node.setup(height_at)
		add_child(node)
		node.set_faction(view.players[cart.owner_id].faction)
		_carts[cart.id] = node
	_carts[cart.id].show_state(MapSpace.to_scene(cart.position), cart.carried, is_home)


## Hauteur du sol que l'on voit : la chaussée, ou la terre à côté.
func height_at(point: Vector2) -> float:
	var height: float = -INF
	for network: RoadNetwork in _networks.values():
		height = maxf(height, RoadMesh.tread_at(network, _ground, point))
	return height if height > -INF else _ground.call(point) as float


func cart_node(cart_id: int) -> Carrier:
	return _carts.get(cart_id)


## La chaussée de ce port, ou null s'il n'a pas de route.
func surface_of(port_id: int) -> MeshInstance3D:
	return _surfaces.get(port_id)
