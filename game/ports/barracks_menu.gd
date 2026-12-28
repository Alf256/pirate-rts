class_name BarracksMenu
extends Control
## Menu en cercle autour d'une taverne du joueur, ouvert par un clic sur elle : recruter,
## armer et compléter les unités à sa portée, l'améliorer et la réparer. Au centre, son nom, sa
## fonction et ses travaux. Il suit la taverne quand la carte bouge, sans jamais sortir de l'écran.
## Une taverne prise par un autre camp s'ouvre aussi : elle dit quoi bâtir. Le Fort est dans le
## menu du port.

signal selected(port_id: int)
signal order_given(order: Order)

const MARGIN: float = 8.0
const FADE_TIME: float = 0.15
## Distance où un clic désigne la taverne.
const PICK_RADIUS: float = 4.5
## Le cercle vise le milieu de la taverne.
const MIDDLE: float = 3.0

## Hauteur de la barre du haut, que le menu ne couvre pas.
var top: float = 0.0

var _view: PlayerView
var _port_id: int = 0

@onready var _wheel: Control = %Wheel
@onready var _actions: ActionRing = %Actions
@onready var _title: Label = %BarracksTitle
@onready var _level: Label = %BarracksLevel
@onready var _effect: Label = %BarracksEffect
@onready var _units: Label = %BarracksUnits
@onready var _works: Label = %BarracksWorks
@onready var _progress: ProgressBar = %BarracksProgress


func _ready() -> void:
	_actions.order_given.connect(_on_order_given)


## Port du joueur dont la taverne se trouve en ce point, ou 0.
static func port_at(view: PlayerView, point: Vector2) -> int:
	for port: Port in view.own_ports():
		var index: int = port.buildings.find(Building.TAVERN)
		if index >= 0 and port.building_places[index].distance_to(point) <= PICK_RADIUS:
			return port.id
	return 0


func show_view(view: PlayerView) -> void:
	_view = view
	if _port_id != 0 and not _has_tavern():
		# Prise ou détruite.
		select(0)
	_refresh()


## Port dont on ouvre la taverne, ou 0 pour fermer.
func select(port_id: int) -> void:
	if port_id == _port_id:
		return
	_port_id = port_id
	visible = port_id != 0
	_refresh()
	if visible:
		_place()
		modulate.a = 0.0
		create_tween().tween_property(self, ^"modulate:a", 1.0, FADE_TIME)
	selected.emit(port_id)


func port_id() -> int:
	return _port_id


func button_for(key: StringName) -> ActionButton:
	return _actions.button_for(key)


func _process(_delta: float) -> void:
	if visible:
		_place()


func _unhandled_input(event: InputEvent) -> void:
	if _port_id != 0 and event.is_action_pressed(&"ui_cancel"):
		select(0)
		get_viewport().set_input_as_handled()
		return
	# Le clic n'est pas retenu : le menu du port et la sélection se ferment d'eux-mêmes.
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if _view == null or click.shift_pressed:
		return
	var point: Variant = MapSpace.under_pointer(get_viewport().get_camera_3d(), click.position)
	select(port_at(_view, point as Vector2) if point != null else 0)


func _has_tavern() -> bool:
	return (
		_view.ports[_port_id].owner_id == _view.player_id
		and _view.ports[_port_id].has_building(Building.TAVERN)
	)


func _refresh() -> void:
	if _port_id == 0 or _view == null:
		return
	var port: Port = _view.ports[_port_id]
	var index: int = port.buildings.find(Building.TAVERN)
	_title.text = Building.NAMES[Building.TAVERN]
	_level.text = "Niveau %d" % port.building_levels[index]
	_effect.text = BarracksActions.describe(
		_view.balance(), Building.TAVERN, port.building_levels[index],
		_view.players[_view.player_id].faction
	)
	_show_works(port, index)
	_units.visible = BarracksActions.recruits_in(_view, Building.TAVERN)
	_units.text = BarracksActions.count_text(BarracksActions.units_near(_view, port))
	_actions.show_actions(BarracksActions.of(_view, port, Building.TAVERN))


func _show_works(port: Port, index: int) -> void:
	_works.hide()
	_progress.hide()
	for site: Worksite in _view.worksites_of(port.id):
		if site.place.is_equal_approx(port.building_places[index]):
			_works.text = WorksitesPanel.works_text(site, port, _view.players[port.owner_id].faction)
			_works.show()
			_progress.value = site.progress()
			_progress.show()


func _on_order_given(order: Order) -> void:
	for sent: Order in BarracksActions.orders_for(_view, _view.ports[_port_id], order):
		order_given.emit(sent)


func _place_on_map() -> Vector2:
	var port: Port = _view.ports[_port_id]
	return port.building_places[port.buildings.find(Building.TAVERN)]


func _place() -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or _view == null or _port_id == 0:
		return
	var tavern: Vector2 = camera.unproject_position(
		MapSpace.to_scene(_place_on_map()) + Vector3.UP * MIDDLE
	)
	var free := Rect2(Vector2(0.0, top), size - Vector2(0.0, top)).grow(-MARGIN)
	var half: Vector2 = _wheel.get_combined_minimum_size() / 2.0
	_wheel.size = half * 2.0
	_wheel.position = (tavern.clamp(free.position + half, free.end - half) - half).round()
