class_name ExtensionPlacement
extends Node3D
## Place d'une extension à bâtir près de son exploitation, commandée depuis le menu de celle-ci :
## son modèle suit le pointeur, vert si elle tient là, avec la clôture qu'aura le domaine.
## Molette : la tourner. Clic gauche : bâtir. Clic droit ou Échap : renoncer.

signal order_given(order: Order)
## Raison pour laquelle on ne peut pas bâtir ici.
signal refused(reason: String)

const FENCE_COLOR: Color = Color(0.86, 0.7, 0.45, 0.95)

var _map: SeaMap
var _felled: Dictionary[int, bool]
var _view: PlayerView
## L'ordre à compléter, ou null.
var _order: Order
var _spot: ExtensionSpot
var _turn: int = 0
var _refusal: String = ""
var _ghost: Node3D
var _outlines: Dictionary[Color, RangeRing] = {}
var _reach := RangeRing.new()
var _fence := RangeRing.new()
var _trees := TreeMarks.new()
var _label := Label3D.new()


## `felled` : arbres abattus, tenus à jour par la carte affichée.
func setup(map: SeaMap, felled: Dictionary[int, bool]) -> void:
	_map = map
	_felled = felled


func _ready() -> void:
	for color: Color in [BuildingPlacement.FREE, BuildingPlacement.BLOCKED]:
		_outlines[color] = RangeRing.new()
		add_child(_outlines[color])
	for line: RangeRing in [_reach, _fence]:
		line.top_level = true
		add_child(line)
	add_child(_trees)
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
	for mesh: GeometryInstance3D in _ghost.find_children("*", "GeometryInstance3D", true, false):
		mesh.transparency = BuildingPlacement.GHOST
	for color: Color in _outlines:
		_outlines[color].show_range(FarmDomain.RADII[extension], color, 0.25)
	var zone: Vector3 = _domain().zone
	_reach.show_on_ground(
		Vector2(zone.x, zone.y), zone.z, BuildingPlacement.LIMIT_COLOR, _map.height_at
	)
	show()
	_follow(get_viewport().get_mouse_position())


func stop() -> void:
	hide()
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null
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
		get_viewport().get_camera_3d(), pointer, _map.height_at
	)
	if point == null:
		return
	var domain: FarmDomain = _domain()
	var last: ExtensionSpot = _spot
	_spot = ExtensionSpot.create(_extension(), domain.home, point as Vector2, _turn)
	_refusal = ExtensionGround.rejection_for(
		_view.balance(), _map, _port(), _view.worksites_of(_port().id), domain, _spot
	)
	position = MapSpace.to_scene(_spot.place) + Vector3.UP * maxf(
		_map.height_at(_spot.place), 0.0
	)
	_ghost.rotation.y = _yaw()
	var is_free: bool = _refusal.is_empty()
	for color: Color in _outlines:
		_outlines[color].visible = color == (
			BuildingPlacement.FREE if is_free else BuildingPlacement.BLOCKED
		)
	_fence.visible = is_free and domain.is_fenced()
	_trees.visible = is_free
	if is_free and (last == null or last.place != _spot.place):
		var trees: PackedInt32Array = ExtensionGround.trees_on(_map, _felled, domain, _spot)
		_trees.show_trees(_map.forest(), trees)
		if domain.is_fenced():
			_fence.show_around(domain.outline(_spot), FENCE_COLOR, _map.height_at)
	_label.text = "Clic gauche : bâtir ici\nMolette : tourner" if is_free else _refusal
	_label.modulate = Color.WHITE if is_free else BuildingPlacement.BLOCKED.lightened(0.7)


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
		home_yaw = FarmhouseNode.turn_in(outward)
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
