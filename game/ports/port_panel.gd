class_name PortPanel
extends PanelContainer
## Port sélectionné par un clic gauche : construire un navire ou annuler.

signal order_given(order: Order)
signal selected(port_id: int)

const PICK_RADIUS: float = 10.0

var _balance := Balance.new()
var _view: PlayerView
var _port_id: int = 0

@onready var _level: Label = $Content/Level
@onready var _status: Label = $Content/Status
@onready var _build: Button = $Content/Build
@onready var _cancel: Button = $Content/Cancel


func _ready() -> void:
	_build.pressed.connect(
		func() -> void: order_given.emit(ConstructionSystem.build_order(_port_id))
	)
	_cancel.pressed.connect(
		func() -> void: order_given.emit(ConstructionSystem.cancel_order(_port_id))
	)


func show_view(view: PlayerView) -> void:
	_view = view
	_refresh()


## Le clic n'est pas retenu : Selection vide la sélection de navires.
func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if _view == null:
		return
	var point: Variant = MapSpace.under_pointer(get_viewport().get_camera_3d(), click.position)
	_port_id = _own_port_at(point as Vector2) if point != null else 0
	selected.emit(_port_id)
	_refresh()


func _own_port_at(point: Vector2) -> int:
	for port: Port in _view.own_ports():
		if port.position.distance_to(point) <= PICK_RADIUS:
			return port.id
	return 0


func _refresh() -> void:
	var port: Port = _view.ports.get(_port_id)
	visible = port != null
	if port == null:
		return
	_level.text = _describe_level(port)
	var max_ships: int = _view.players[_view.player_id].max_ships
	var has_room: bool = _view.has_fleet_room()
	_build.visible = not port.is_building()
	_build.disabled = not has_room
	_cancel.visible = port.is_building()
	if port.is_building():
		_status.text = "Navire prêt dans %s" % Countdown.text(port.build_time_left)
	elif has_room:
		_status.text = "Flotte : %d/%d navires" % [_view.fleet_places_used(), max_ships]
	else:
		_status.text = "Flotte pleine : %d navires au maximum" % max_ships


func _describe_level(port: Port) -> String:
	if port.level > _balance.port_level_experience.size():
		return "Port niveau %d (maximum)" % port.level
	return "Port niveau %d  ·  expérience %d/%d" % [
		port.level, port.experience, _balance.port_level_experience[port.level - 1]
	]
