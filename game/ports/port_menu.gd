class_name PortMenu
extends Control
## Menu en cercle autour du port sélectionné : ses constructions et ses améliorations
## sur le cercle, son niveau et son stock au centre, ses colons, son raffinage et les
## commandes de la métropole à côté.
## Il suit le port quand la carte bouge, sans jamais sortir de l'écran.

signal selected(port_id: int)
signal order_given(order: Order)
## Le joueur doit choisir où ces colons bâtiront.
signal place_wanted(building: int, settlers_id: int)
## De même pour une exploitation.
signal deposit_wanted(goods: int, settlers_id: int)

const MARGIN: float = 8.0
const FADE_TIME: float = 0.15
## Le cercle vise le milieu du port, un peu au-dessus de l'eau.
const PORT_MIDDLE: float = 3.0

## Hauteur de la barre du haut, que le menu ne couvre pas.
var top: float = 0.0

## La minimap reste visible à côté du menu.
var _kept_free: Rect2
var _view: PlayerView
var _port_id: int = 0

@onready var _panel: PortPanel = %PortPanel
@onready var _actions: PortActions = %PortActions
@onready var _refining: RefiningPanel = %RefiningPanel
@onready var _commission: CommissionPanel = %CommissionPanel
@onready var _wheel: Control = %Wheel
@onready var _side: PanelContainer = %Side
@onready var _side_lines: VBoxContainer = %SideLines


func _ready() -> void:
	_panel.selected.connect(_on_port_selected)
	_actions.order_given.connect(order_given.emit)
	_actions.place_wanted.connect(place_wanted.emit)
	_actions.deposit_wanted.connect(deposit_wanted.emit)
	_refining.order_given.connect(order_given.emit)
	_commission.order_given.connect(order_given.emit)


func show_view(view: PlayerView) -> void:
	_view = view
	_panel.show_view(view)
	_actions.show_view(view)
	_show_side()
	if _port_id != 0 and view.ports[_port_id].owner_id != view.player_id:
		# Pris par un ennemi.
		select(0)


## 0 : aucun port.
func select(port_id: int) -> void:
	_panel.select(port_id)


func set_builder(settlers_id: int) -> void:
	_actions.set_builder(settlers_id)


## Place les lignes des colons à côté du cercle.
func host(lines: Control) -> void:
	lines.reparent(_side_lines, false)


func port_id() -> int:
	return _port_id


## `kept_free` : partie de l'écran que les colons ne couvrent pas.
func open(kept_free: Rect2) -> void:
	_kept_free = kept_free
	if visible:
		return
	_place()
	modulate.a = 0.0
	create_tween().tween_property(self, ^"modulate:a", 1.0, FADE_TIME)
	show()


func wheel_rect() -> Rect2:
	return _wheel.get_global_rect()


func side_rect() -> Rect2:
	return _side.get_global_rect()


func _process(_delta: float) -> void:
	if visible:
		_place()


func _unhandled_input(event: InputEvent) -> void:
	if _port_id != 0 and event.is_action_pressed(&"ui_cancel"):
		select(0)
		get_viewport().set_input_as_handled()


func _on_port_selected(port_id: int) -> void:
	_port_id = port_id
	_actions.show_selected(port_id)
	_show_side()
	selected.emit(port_id)


func _show_side() -> void:
	var port: Port = _view.ports.get(_port_id) if _view != null else null
	if port != null:
		_refining.show_port(port, _view.balance(), _view.players[port.owner_id].faction)
		_commission.show_port(port, _view)


func _place() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or _view == null or not _view.ports.has(_port_id):
		return
	var port: Vector2 = camera.unproject_position(
		MapSpace.to_scene(_view.ports[_port_id].position) + Vector3.UP * PORT_MIDDLE
	)
	var free := Rect2(Vector2(0.0, top), size - Vector2(0.0, top)).grow(-MARGIN)
	var half: Vector2 = _wheel.get_combined_minimum_size().max(_actions.ring_size()) / 2.0
	var center: Vector2 = port.clamp(free.position + half, free.end - half)
	_wheel.size = half * 2.0
	_wheel.position = (center - half).round()
	# Les colons vont du côté qui a de la place, à droite de préférence.
	_side.reset_size()
	var place := Vector2(center.x + half.x + MARGIN, center.y - _side.size.y / 2.0)
	if place.x + _side.size.x > free.end.x:
		place.x = center.x - half.x - MARGIN - _side.size.x
	place.y = clampf(place.y, free.position.y, free.end.y - _side.size.y)
	_side.position = place.round()
	var covered: Rect2 = _side.get_global_rect().grow(MARGIN).intersection(_kept_free)
	if covered.has_area():
		_side.position.y -= covered.size.y
