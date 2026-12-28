class_name OpeningPlacement
extends Node3D
## Choix du gisement où bâtir une exploitation : ceux qui conviennent s'allument et
## montrent ce qu'ils deviendront. Molette : tourner la maison. Clic gauche : bâtir. Clic droit ou Échap : renoncer.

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
var _port_id: int = 0
## Quarts de tour de la maison.
var _turn: int = 0
var _label := Label3D.new()


func setup(map: SeaMap, deposits: DepositDisplay) -> void:
	_map = map
	_deposits = deposits


func _ready() -> void:
	_label.text = "Clic gauche : bâtir ici\nMolette : tourner la maison"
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


func start(goods: int, port_id: int) -> void:
	stop()
	_goods = goods
	_port_id = port_id
	var site: Deposit = _site()
	if site == null:
		return
	position = _deposits.node_for(site).position
	_deposits.node_for(site).set_village(_view.faction_of(_view.player_id) == Faction.ISLANDER)
	_deposits.show_choices([site])
	_turn = 0
	_show_house(site)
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
	if click != null and click.button_index in BuildingPlacement.TURNING_BUTTONS:
		# La caméra ne zoome pas pendant ce temps.
		get_viewport().set_input_as_handled()
		if click.pressed:
			_turn = posmod(
				_turn + BuildingPlacement.TURNING_BUTTONS[click.button_index], OpeningSystem.QUARTERS
			)
			_show_house(_site())
		return
	if click == null or click.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		return
	get_viewport().set_input_as_handled()
	if click.pressed:
		return
	if click.button_index == MOUSE_BUTTON_RIGHT:
		stop()
	elif _deposits.deposit_under(click.position) == _site():
		order_given.emit(OpeningSystem.open_order(_port_id, _goods, _turn))
		stop()
	else:
		refused.emit("Cliquez sur le gisement allumé en vert")


func _show_house(site: Deposit) -> void:
	_deposits.node_for(site).show_choice_house(
		_view.players[_view.player_id].faction, _map.farm_yard(site), _turn
	)


## Gisement où ce port peut bâtir, ou rien si le choix n'a plus de sens.
func _site() -> Deposit:
	var port: Port = _view.ports.get(_port_id) if _view != null else null
	if port == null or port.owner_id != _view.player_id or not OpeningSystem.is_needed(
		port, _view.worksites_of(_port_id), _goods
	):
		return null
	return OpeningSystem.site_of(_map, port, _view.balance().harvest_range, _goods)
