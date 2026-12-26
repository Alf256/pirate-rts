class_name OpeningPlacement
extends Node3D
## Choix du gisement où bâtir une exploitation : ceux qui conviennent s'allument et
## montrent ce qu'ils deviendront. Clic gauche : bâtir. Clic droit ou Échap : renoncer.

signal order_given(order: Order)
## Raison pour laquelle on ne peut pas bâtir ici.
signal refused(reason: String)
## Le gisement est hors de l'écran : la caméra doit y aller.
signal looked_at(point: Vector2)

const LABEL_HEIGHT: float = 11.0
## Bord de l'écran où un gisement est trop peu visible.
const EDGE: float = 90.0

var _map: SeaMap
var _deposits: DepositDisplay
var _view: PlayerView
var _goods: int = Goods.NONE
var _settlers_id: int = 0
var _label := Label3D.new()


func setup(map: SeaMap, deposits: DepositDisplay) -> void:
	_map = map
	_deposits = deposits


func _ready() -> void:
	_label.text = "Clic gauche : bâtir ici"
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	# Par-dessus le feuillage.
	_label.render_priority = 11
	_label.outline_render_priority = 10
	_label.pixel_size = 0.06
	_label.font_size = 56
	_label.outline_size = 14
	_label.position.y = LABEL_HEIGHT
	add_child(_label)
	SignScale.follow(self, [_label], 4.0)
	hide()


func show_view(view: PlayerView) -> void:
	_view = view
	if visible and _site() == null:
		stop()


func start(goods: int, settlers_id: int) -> void:
	stop()
	_goods = goods
	_settlers_id = settlers_id
	var site: Deposit = _site()
	if site == null:
		return
	position = _deposits.node_for(site).position
	_deposits.show_choices([site])
	show()
	var free: Rect2 = get_viewport().get_visible_rect().grow(-EDGE)
	if not free.has_point(get_viewport().get_camera_3d().unproject_position(position)):
		looked_at.emit(site.position)


func stop() -> void:
	if visible:
		hide()
		_deposits.show_choices([])


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed(&"ui_cancel"):
		stop()
		get_viewport().set_input_as_handled()
		return
	var click := event as InputEventMouseButton
	if click == null or click.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return
	get_viewport().set_input_as_handled()
	if click.pressed:
		return
	if click.button_index == MOUSE_BUTTON_RIGHT:
		stop()
	elif _deposits.deposit_under(click.position) == _site():
		order_given.emit(OpeningSystem.open_order(_settlers_id, _goods))
		stop()
	else:
		refused.emit("Cliquez sur le gisement allumé en vert")


## Gisement où ces colons peuvent bâtir, ou rien si le choix n'a plus de sens.
func _site() -> Deposit:
	if _view == null or not _view.settlers.has(_settlers_id):
		return null
	var unit: Settlers = _view.settlers[_settlers_id]
	if unit.is_building() or not OpeningSystem.is_needed(
		_view.ports[unit.port_id], _view.settlers_of(unit.port_id), _goods
	):
		return null
	return OpeningSystem.site_of(
		_map, _view.ports[unit.port_id], _view.balance().harvest_range, _goods
	)
