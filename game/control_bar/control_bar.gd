class_name ControlBar
extends Control
## La minimap en bas à droite et, selon la sélection, le menu en cercle d'un port, d'une
## caserne ou d'un bâtiment, ou un petit panneau en bas à gauche pour des navires, des
## soldats, ou les deux.

signal order_given(order: Order)
signal port_selected(port_id: int)
## Port dont le menu est ouvert, ou 0.
signal port_opened(port_id: int)
## Le joueur doit choisir où ce port bâtira.
signal place_wanted(building: int, port_id: int)
## Une extension d'exploitation dont le joueur choisit la place.
signal extension_wanted(order: Order)
## Le joueur doit choisir le gisement où ce port bâtira une exploitation.
signal deposit_wanted(goods: int, port_id: int)

const FADE_TIME: float = 0.2

var _view: PlayerView
var _is_placing: bool = false

@onready var minimap: Minimap = %Minimap
@onready var _port_menu: PortMenu = %PortMenu
@onready var _barracks_menu: BarracksMenu = %BarracksMenu
@onready var building_menu: BuildingMenu = %BuildingMenu
@onready var _soldiers_panel: SoldiersPanel = %SoldiersPanel
@onready var _ship_panel: ShipPanel = %ShipPanel
@onready var _ammo_choice: AmmoChoice = %AmmoChoice
@onready var fire_controls: FireControls = %FireControls
@onready var _ship_help: ShipHelp = %ShipHelp
@onready var wind_rose: WindRose = %WindRose
@onready var _night_sign: NightSign = %NightSign
@onready var _panel: PanelContainer = %Panel
@onready var _ships: Control = %Ships


func _ready() -> void:
	_port_menu.selected.connect(_on_port_selected)
	_port_menu.order_given.connect(order_given.emit)
	_port_menu.place_wanted.connect(place_wanted.emit)
	_port_menu.deposit_wanted.connect(deposit_wanted.emit)
	_barracks_menu.order_given.connect(order_given.emit)
	building_menu.order_given.connect(order_given.emit)
	building_menu.extension_wanted.connect(extension_wanted.emit)
	_port_menu.yield_to(building_menu.is_under)
	_ship_panel.order_given.connect(order_given.emit)
	_ammo_choice.order_given.connect(order_given.emit)
	fire_controls.order_given.connect(order_given.emit)
	_soldiers_panel.order_given.connect(order_given.emit)


func show_view(view: PlayerView) -> void:
	_view = view
	_port_menu.show_view(view)
	_barracks_menu.show_view(view)
	building_menu.show_view(view)
	_soldiers_panel.show_view(view)
	_ship_panel.show_view(view)
	_ammo_choice.show_view(view)
	fire_controls.show_view(view)
	_ship_help.show_view(view)
	minimap.show_view(view)
	wind_rose.show_view(view)
	_night_sign.show_view(view)
	_refresh_panel()


func set_selected(ship_ids: Array[int]) -> void:
	if not ship_ids.is_empty():
		_port_menu.select(0)
		_barracks_menu.select(0)
		building_menu.close()
	_ship_panel.set_selected(ship_ids)
	_ammo_choice.set_selected(ship_ids)
	fire_controls.set_selected(ship_ids)
	_ship_help.set_selected(ship_ids)
	_refresh_panel()


func select_soldiers(soldiers_ids: Array[int]) -> void:
	if not soldiers_ids.is_empty():
		_port_menu.select(0)
		_barracks_menu.select(0)
		building_menu.close()
	_soldiers_panel.show_selected(soldiers_ids)
	_refresh_panel()


## Ouvre le menu de ce port, comme un clic sur lui.
func open_port(port_id: int) -> void:
	_port_menu.select(port_id)


## Le menu s'efface pendant que le joueur choisit la place d'un bâtiment.
func set_placing(is_placing: bool) -> void:
	_is_placing = is_placing
	_refresh_panel()


## Le menu d'un port reste sous la barre du haut.
func fit_below(top: float) -> void:
	_port_menu.top = top
	_barracks_menu.top = top
	building_menu.top = top


func _on_port_selected(port_id: int) -> void:
	if port_id != 0:
		_barracks_menu.select(0)
		building_menu.close()
	port_selected.emit(port_id)
	_refresh_panel()


## Rien n'est sélectionné : tout disparaît et laisse passer les clics.
func _refresh_panel() -> void:
	if _port_menu.port_id() != 0 and not _is_placing:
		_port_menu.open(minimap.get_global_rect())
	else:
		_port_menu.hide()
	port_opened.emit(_port_menu.port_id() if _port_menu.visible else 0)
	_ships.visible = _ship_panel.visible
	# À côté des soldats, la barre passerait sous la boussole.
	_ammo_choice.set_squeezed(_soldiers_panel.visible)
	_ship_panel.set_squeezed(_soldiers_panel.visible)
	var is_wanted: bool = _ship_panel.visible or _soldiers_panel.visible
	if is_wanted and not _panel.visible:
		_panel.modulate.a = 0.0
		_panel.create_tween().tween_property(_panel, ^"modulate:a", 1.0, FADE_TIME)
	_panel.visible = is_wanted
