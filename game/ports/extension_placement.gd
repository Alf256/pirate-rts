class_name ExtensionPlacement
extends Node3D
## Place d'une extension à bâtir près de son exploitation, commandée depuis le menu de celle-ci :
## son modèle suit le pointeur, vert si elle tient là, et la clôture du domaine s'agrandit avec lui.
## Molette : la tourner. Clic gauche : bâtir. Clic droit ou Échap : renoncer.

signal order_given(order: Order)
## Raison pour laquelle on ne peut pas bâtir ici.
signal refused(reason: String)
## La clôture en place s'efface devant celle qui suit le pointeur, puis revient. `goods` et
## `place` désignent l'exploitation comme dans un ordre.
signal fence_covered(port_id: int, goods: int, place: Vector2, is_covered: bool)

## Les chemins se retracent quand le pointeur s'est écarté d'autant.
const RETRACE: float = 0.4

var _map: SeaMap
var _ground: Callable
var _view: PlayerView
## L'ordre à compléter, ou null.
var _order: Order
var _spot: ExtensionSpot
var _turn: int = 0
var _refusal: String = ""
var _ghost: Node3D
var _outlines: Dictionary[Color, RangeRing] = {}
## La clôture qu'aura le domaine.
var _fence := FarmFence.new()
## Les chemins de terre qu'il aura.
var _trails := FarmTrails.new()
## La place pour laquelle ils sont tracés.
var _trailed := Vector2.INF
var _trailed_turn: int = 0
## Le blé qui viendra avec un moulin, ou null.
var _wheat: Node3D
var _label := Label3D.new()


## `ground` donne la hauteur du sol affiché en un point de la carte.
func setup(map: SeaMap, ground: Callable) -> void:
	_map = map
	_ground = ground


func _ready() -> void:
	for color: Color in [BuildingPlacement.FREE, BuildingPlacement.BLOCKED]:
		_outlines[color] = RangeRing.new()
		add_child(_outlines[color])
	_fence.top_level = true
	_fence.hide()
	add_child(_fence)
	_trails.top_level = true
	_trails.hide()
	add_child(_trails)
	BuildingPlacement.dress(_label)
	add_child(_label)
	SignScale.follow(self, [_label], 4.0)
	hide()


func show_view(view: PlayerView) -> void:
	_view = view
	if visible and not _can_build():
		stop()


## `order` : l'extension voulue, sans sa place.
func start(order: Order) -> void:
	stop()
	_order = order
	_turn = 0
	if not _can_build():
		_order = null
		return
	var extension: int = _extension()
	var faction: int = _view.players[_view.player_id].faction
	var index: int = _index()
	var building: int = Building.NONE if index < 0 else _port().buildings[index]
	var goods: int = _order.goods if index < 0 else Building.HARVESTS[building]
	var finished: PackedScene = ExtensionModels.scene(extension, faction, goods, building)
	_ghost = Node3D.new()
	add_child(_ghost)
	var model: Node3D = (
		ReserveModels.create(faction, goods, 1, building) if extension == FarmExtension.RESERVE
		else FactionModels.create(finished)
	)
	_ghost.add_child(model)
	_ghost.scale = Vector3.ONE * ExtensionModels.size_of(extension)
	if not ExtensionModels.is_centred(extension):
		model.position -= ExtensionModels.foot_of(finished)
	# Les ailes d'un moulin et la roue d'une scie à eau.
	TownLife.animate(model, faction, ExtensionModels.size_of(extension))
	if extension == FarmExtension.MILL and _map.farm_yard(_deposit()).has_wheat:
		_wheat = _wheat_ghost()
		_fence.add_sibling(_wheat)
	for ghost: Node3D in [_ghost, _wheat]:
		if ghost == null:
			continue
		for mesh: GeometryInstance3D in ghost.find_children("*", "GeometryInstance3D", true, false):
			mesh.transparency = BuildingPlacement.GHOST
	for color: Color in _outlines:
		_outlines[color].show_range(FarmDomain.RADII[extension], color, 0.25)
	show()
	_follow(get_viewport().get_mouse_position())


func stop() -> void:
	hide()
	_trails.hide()
	_trailed = Vector2.INF
	_cover_fence(false)
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null
	if _wheat != null:
		_wheat.queue_free()
		_wheat = null
	_order = null
	_spot = null


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel"):
		stop()
		get_viewport().set_input_as_handled()
		return
	var click := event as InputEventMouseButton
	if click == null:
		return
	if click.button_index in BuildingPlacement.TURNING_BUTTONS:
		# La caméra ne zoome pas pendant ce temps.
		get_viewport().set_input_as_handled()
		if click.pressed:
			_turn = posmod(
				_turn + BuildingPlacement.TURNING_BUTTONS[click.button_index], Building.TURNS
			)
			_follow(click.position)
		return
	if click.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return
	get_viewport().set_input_as_handled()
	if click.pressed:
		return
	if click.button_index == MOUSE_BUTTON_RIGHT:
		stop()
		return
	_follow(click.position)
	if _spot == null:
		return
	if not _refusal.is_empty():
		refused.emit(_refusal)
		return
	order_given.emit(FarmExtensionSystem.at(_order, _spot.place, _spot.turn))
	stop()


func _process(_delta: float) -> void:
	if visible:
		_follow(get_viewport().get_mouse_position())


func _follow(pointer: Vector2) -> void:
	var point: Variant = MapSpace.ground_under_pointer(
		get_viewport().get_camera_3d(), pointer, _ground
	)
	if point == null:
		return
	var domain: FarmDomain = _domain()
	_spot = ExtensionSpot.create(_extension(), domain.home, point as Vector2, _turn)
	_refusal = ExtensionGround.rejection_for(
		_view.balance(), _map, _port(), _view.worksites_of(_port().id), domain, _spot
	)
	position = MapSpace.to_scene(_spot.place) + Vector3.UP * maxf(
		_ground.call(_spot.place) as float, 0.0
	)
	_ghost.rotation.y = _yaw()
	var is_free: bool = _refusal.is_empty()
	for color: Color in _outlines:
		_outlines[color].visible = color == (
			BuildingPlacement.FREE if is_free else BuildingPlacement.BLOCKED
		)
	# Trop loin, le domaine garde sa clôture.
	_cover_fence(domain.is_fenced() and domain.reaches(_spot))
	if _wheat != null:
		_wheat.visible = _fence.visible
	if _fence.visible:
		_fence.show_around(domain.outline(_spot), domain.ways() + _port().roads, _ground)
	_trails.visible = is_free
	if is_free:
		_show_trails(domain)
	_label.text = "Clic gauche : bâtir ici\nMolette : tourner" if is_free else _refusal
	_label.modulate = Color.WHITE if is_free else BuildingPlacement.BLOCKED.lightened(0.7)


func _show_trails(domain: FarmDomain) -> void:
	if _trailed.distance_to(_spot.place) < RETRACE and _trailed_turn == _turn:
		return
	_trailed = _spot.place
	_trailed_turn = _turn
	var faction: int = _view.players[_view.player_id].faction
	var index: int = _index()
	_trails.show_trails(domain, (
		FarmTrails.home_of(domain, PortDisplay.building_yaw(
			_map, _port().buildings[index], _order.target, _port().building_turns[index]
		), faction) if index >= 0
		else FarmTrails.home_in(
			_map.farm_yard(_deposit()), _port().opened_turns.get(_order.goods, 0), faction
		)
	), _ground, _spot)


func _wheat_ghost() -> Node3D:
	var place: Vector2 = _map.farm_yard(_deposit()).wheat_place()
	var wheat: Node3D = WheatFieldNode.create_model()
	(wheat.get_node(^"Plants") as FieldPlants).show_grown()
	wheat.top_level = true
	wheat.transform = Transform3D(
		Basis(Vector3.UP, -_map.gate_turn(_deposit(), _port().position)).scaled(
			Vector3.ONE * ModelScale.DEPOSIT
		), MapSpace.to_scene(place) + Vector3.UP * maxf(_ground.call(place) as float, 0.0)
	)
	return wheat


func _cover_fence(is_covered: bool) -> void:
	if is_covered == _fence.visible:
		return
	_fence.visible = is_covered
	fence_covered.emit(_order.target_id, _order.goods, _order.target, is_covered)


func _yaw() -> float:
	var index: int = _index()
	var home_yaw: float
	var outward := Vector2.ZERO
	if index >= 0:
		home_yaw = PortDisplay.building_yaw(
			_map, _port().buildings[index], _order.target, _port().building_turns[index]
		)
	else:
		outward = _map.farm_yard(_deposit()).outward
		home_yaw = FarmhouseNode.home_yaw(outward, _port().opened_turns.get(_order.goods, 0))
	return ExtensionModels.yaw_of(_extension(), outward, home_yaw, _turn)


func _domain() -> FarmDomain:
	var sites: Array[Worksite] = _view.worksites_of(_port().id)
	if _index() >= 0:
		return FarmDomain.of_building(_view.balance(), _map, _port(), sites, _index())
	return FarmDomain.of_farm(_view.balance(), _map, _port(), sites, _deposit())


func _deposit() -> Deposit:
	return _map.deposit_for(_port().position, _view.balance().harvest_range, _order.goods)


func _extension() -> int:
	return FarmExtensionSystem.EXTENSIONS[_order.type]


## Rang de la scierie ou de la cabane de pêcheur, ou -1 pour un gisement.
func _index() -> int:
	return -1 if _order.goods != Goods.NONE else _port().building_at(_order.target)


## Faux si le port ou son exploitation est perdu.
func _can_build() -> bool:
	return (
		_view != null and _order != null and _port() != null
		and _port().owner_id == _view.player_id
		and (_order.goods in _port().opened if _order.goods != Goods.NONE else _index() >= 0)
	)


func _port() -> Port:
	return _view.ports.get(_order.target_id)
