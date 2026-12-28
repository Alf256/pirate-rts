class_name BuildingPlacement
extends Node3D
## Place d'un bâtiment à construire : son modèle suit le pointeur, vert si l'on
## peut bâtir ici. Molette : le tourner. Clic gauche : bâtir. Clic droit ou Échap :
## renoncer.

signal order_given(order: Order)
## Raison pour laquelle on ne peut pas bâtir ici.
signal refused(reason: String)

const FREE: Color = Color(0.5, 1.0, 0.5, 0.9)
const BLOCKED: Color = Color(1.0, 0.4, 0.3, 0.9)
const REACH_COLOR: Color = Color(1.0, 0.86, 0.45, 0.5)
const LIMIT_COLOR: Color = Color(1.0, 0.9, 0.55, 0.85)
const GHOST: float = 0.35
const TURNING_BUTTONS: Dictionary[int, int] = {
	MOUSE_BUTTON_WHEEL_UP: 1,
	MOUSE_BUTTON_WHEEL_DOWN: -1,
}
const LABEL_HEIGHT: float = 16.0

var _map: SeaMap
var _felled: Dictionary[int, bool]
var _view: PlayerView
var _building: int = Building.NONE
var _port_id: int = 0
var _refusal: String = ""
var _place: Vector2
## Crans de rotation choisis.
var _turn: int = 0
var _ghost: Node3D
var _outlines: Dictionary[Color, RangeRing] = {}
var _reach := RangeRing.new()
## L'arc que couvrira le canon d'une Tour posée ici.
var _gun_arcs := GunArcs.new()
## Ce que coupera une scierie posée ici.
var _trees := TreeMarks.new()
var _label := Label3D.new()


## `felled` : arbres abattus, tenus à jour par la carte affichée.
func setup(map: SeaMap, felled: Dictionary[int, bool]) -> void:
	_map = map
	_felled = felled


func _ready() -> void:
	var balance := Balance.new()
	for color: Color in [FREE, BLOCKED]:
		var ring := RangeRing.new()
		ring.show_range(balance.building_radius, color, 0.25)
		add_child(ring)
		_outlines[color] = ring
	_reach.top_level = true
	add_child(_reach)
	add_child(_trees)
	add_child(_gun_arcs)
	dress(_label)
	add_child(_label)
	SignScale.follow(self, [_label], 4.0)
	hide()


## Ce que dit la place sous le pointeur, au-dessus d'elle.
static func dress(label: Label3D) -> void:
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	# Par-dessus le feuillage.
	label.render_priority = 11
	label.outline_render_priority = 10
	label.pixel_size = 0.06
	label.font_size = 56
	label.outline_size = 14
	label.position.y = LABEL_HEIGHT


func show_view(view: PlayerView) -> void:
	_view = view
	if visible and not _can_build():
		stop()


func start(building: int, port_id: int) -> void:
	stop()
	_building = building
	_port_id = port_id
	_turn = 0
	if not _can_build():
		return
	_ghost = FactionModels.create(FactionModels.building_scene(
		building, _view.players[_view.player_id].faction
	))
	_ghost.scale = Vector3.ONE * ModelScale.BUILDING
	for mesh: GeometryInstance3D in _ghost.find_children("*", "GeometryInstance3D", true, false):
		mesh.transparency = GHOST
	PortCannon.mount(_ghost)
	add_child(_ghost)
	var zone: Vector3 = BuildingGround.zone_of(_view.balance(), _map, _port().position, building)
	_reach.show_on_ground(Vector2(zone.x, zone.y), zone.z, LIMIT_COLOR, _map.height_at)
	_trees.visible = building == Building.SAWMILL
	_gun_arcs.visible = building == Building.TOWER
	show()
	_follow(get_viewport().get_mouse_position())


func stop() -> void:
	hide()
	if _ghost != null:
		_ghost.queue_free()
		_ghost = null
	_building = Building.NONE


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel"):
		stop()
		get_viewport().set_input_as_handled()
		return
	var click := event as InputEventMouseButton
	if click != null and click.button_index in TURNING_BUTTONS:
		# La caméra ne zoome pas pendant ce temps.
		get_viewport().set_input_as_handled()
		if click.pressed and Building.can_turn(_building):
			_turn = posmod(_turn + TURNING_BUTTONS[click.button_index], Building.TURNS)
			_follow(click.position)
		return
	if click == null or click.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return
	get_viewport().set_input_as_handled()
	if click.pressed:
		return
	if click.button_index == MOUSE_BUTTON_RIGHT:
		stop()
		return
	_follow(click.position)
	if not _refusal.is_empty():
		refused.emit(_refusal)
		return
	order_given.emit(BuildingSystem.build_order(_port_id, _building, _place, _turn))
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
	_place = point
	var port: Port = _port()
	var sites: Array[Worksite] = _view.worksites_of(port.id)
	_refusal = BuildingGround.rejection_for(
		_view.balance(), _map, _felled, port.position,
		BuildingGround.taken_by(_map, port, sites), _building, _place, _turn,
		Barracks.is_village_of(_view.balance(), _view.player_id)
	)
	if _refusal.is_empty():
		_refusal = BuildingGround.refusal_of_farms(_view.balance(), _map, port, sites, _place)
	position = MapSpace.to_scene(_place) + Vector3.UP * maxf(_map.height_at(_place), 0.0)
	_ghost.rotation.y = PortDisplay.building_yaw(
		_map, _building, _place, _turn
	)
	for color: Color in _outlines:
		_outlines[color].visible = color == (FREE if _refusal.is_empty() else BLOCKED)
	if _building == Building.SAWMILL:
		_show_trees()
	elif _building == Building.TOWER:
		_show_gun_arcs()
	_label.text = _refusal
	if _refusal.is_empty():
		_label.text = "Clic gauche : bâtir ici"
		if Building.can_turn(_building):
			_label.text += "\nMolette : tourner"
		if _building == Building.SAWMILL:
			_label.text += "\n%d arbres à couper" % _trees.multimesh.instance_count
	_label.modulate = Color.WHITE if _refusal.is_empty() else BLOCKED.lightened(0.7)


func _show_trees() -> void:
	_trees.show_trees(_map.forest(), Sawmill.trees_around(
		_view.balance(), _map, _felled, _place
	))


func _show_gun_arcs() -> void:
	var balance: Balance = _view.balance()
	_gun_arcs.show_guns(PortGun.on(
		Building.TOWER, _place, Doorway.heading_of(_map, Building.TOWER, _place, _turn), 1,
		balance.tower_cannons[0]
	), balance, _map.height_at, REACH_COLOR)


func _can_build() -> bool:
	return _view != null and _port() != null and _port().owner_id == _view.player_id


func _port() -> Port:
	return _view.ports.get(_port_id)
