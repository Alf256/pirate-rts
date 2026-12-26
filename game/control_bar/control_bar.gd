class_name ControlBar
extends Control
## La minimap en bas à droite et, selon la sélection, le menu en cercle d'un port, d'une
## caserne ou d'une exploitation, ou un petit panneau en bas à gauche pour des navires, des colons ou des soldats.
## Seuls les navires et les soldats s'y montrent ensemble.

signal order_given(order: Order)
signal port_selected(port_id: int)
## Port dont le menu est ouvert, ou 0.
signal port_opened(port_id: int)
## Le joueur doit choisir où ces colons bâtiront.
signal place_wanted(building: int, settlers_id: int)
## Le joueur doit choisir le gisement où ces colons bâtiront une exploitation.
signal deposit_wanted(goods: int, settlers_id: int)
## 0 : aucune unité de colons choisie.
signal settlers_chosen(settlers_id: int)

const FADE_TIME: float = 0.2
const SEND_HELP: String = "Clic droit sur un arbre ou une exploitation : y envoyer ces colons"
const BUILD_HELP: String = "\nClic sur leur port : bâtir, exploiter une ressource, améliorer"

var _view: PlayerView
## Vrai si le joueur a choisi le port lui-même, et pas seulement des colons.
var _is_port_open: bool = false
var _is_placing: bool = false
var _settlers_count: int = 1

@onready var minimap: Minimap = %Minimap
@onready var _port_menu: PortMenu = %PortMenu
@onready var _barracks_menu: BarracksMenu = %BarracksMenu
@onready var exploitation_menu: ExploitationMenu = %ExploitationMenu
@onready var _zones: HBoxContainer = %Zones
@onready var _settlers_zone: VBoxContainer = %Settlers
@onready var _settlers_panel: SettlersPanel = %SettlersPanel
@onready var _settlers_help: Label = %SettlersHelp
@onready var _soldiers_panel: SoldiersPanel = %SoldiersPanel
@onready var _ship_panel: ShipPanel = %ShipPanel
@onready var _attack_gauges: AttackGauges = %AttackGauges
@onready var _ship_help: ShipHelp = %ShipHelp
@onready var _wind_rose: WindRose = %WindRose
@onready var _night_sign: NightSign = %NightSign
@onready var _panel: PanelContainer = %Panel


func _ready() -> void:
	_port_menu.selected.connect(_on_port_selected)
	_settlers_panel.builder_changed.connect(_port_menu.set_builder)
	_settlers_panel.chosen_changed.connect(_on_settlers_chosen)
	_port_menu.order_given.connect(order_given.emit)
	_port_menu.place_wanted.connect(place_wanted.emit)
	_port_menu.deposit_wanted.connect(deposit_wanted.emit)
	_barracks_menu.order_given.connect(order_given.emit)
	exploitation_menu.order_given.connect(order_given.emit)
	_ship_panel.order_given.connect(order_given.emit)
	_soldiers_panel.order_given.connect(order_given.emit)


func show_view(view: PlayerView) -> void:
	_view = view
	_port_menu.show_view(view)
	_barracks_menu.show_view(view)
	exploitation_menu.show_view(view)
	_settlers_panel.show_view(view)
	_soldiers_panel.show_view(view)
	_ship_panel.show_view(view)
	_attack_gauges.show_view(view)
	_ship_help.show_view(view)
	minimap.show_view(view)
	_wind_rose.show_view(view)
	_night_sign.show_view(view)
	_refresh_panel()


func set_selected(ship_ids: Array[int]) -> void:
	if not ship_ids.is_empty():
		_port_menu.select(0)
		_barracks_menu.select(0)
		exploitation_menu.close()
	_ship_panel.set_selected(ship_ids)
	_attack_gauges.set_selected(ship_ids)
	_ship_help.set_selected(ship_ids)
	_refresh_panel()


## Choisit cette unité. Le menu de son port reste fermé : la carte autour reste libre.
func select_settlers(settlers_id: int) -> void:
	_port_menu.select(_view.settlers[settlers_id].port_id)
	_is_port_open = false
	_settlers_panel.choose(settlers_id)
	_refresh_panel()


## Toutes les unités de colons choisies, à appeler après `select_settlers`.
func show_settlers_group(settlers_ids: Array[int]) -> void:
	_settlers_count = settlers_ids.size()
	_settlers_panel.show_group(settlers_ids)
	_refresh_panel()


func select_soldiers(soldiers_ids: Array[int]) -> void:
	if not soldiers_ids.is_empty():
		_port_menu.select(0)
		_barracks_menu.select(0)
		exploitation_menu.close()
	_soldiers_panel.show_selected(soldiers_ids)
	_refresh_panel()


## Le menu s'efface pendant que le joueur choisit la place d'un bâtiment.
func set_placing(is_placing: bool) -> void:
	_is_placing = is_placing
	_refresh_panel()


## Le menu d'un port reste sous la barre du haut.
func fit_below(top: float) -> void:
	_port_menu.top = top
	_barracks_menu.top = top
	exploitation_menu.top = top


func _on_port_selected(port_id: int) -> void:
	_is_port_open = port_id != 0
	if port_id != 0:
		_barracks_menu.select(0)
		exploitation_menu.close()
	_settlers_panel.show_selected(port_id)
	port_selected.emit(port_id)
	_refresh_panel()


func _on_settlers_chosen(settlers_id: int) -> void:
	_settlers_count = 1
	settlers_chosen.emit(settlers_id)


## Rien n'est sélectionné : tout disparaît et laisse passer les clics.
func _refresh_panel() -> void:
	if _is_port_open and not _is_placing:
		_port_menu.open(minimap.get_global_rect())
	else:
		_port_menu.hide()
	port_opened.emit(_port_menu.port_id() if _port_menu.visible else 0)
	var is_hosted: bool = _port_menu.is_ancestor_of(_settlers_zone)
	if _is_port_open and not is_hosted:
		_port_menu.host(_settlers_zone)
	elif is_hosted and not _is_port_open:
		_settlers_zone.reparent(_zones, false)
	_settlers_zone.visible = _settlers_panel.visible
	_settlers_help.text = SEND_HELP
	if not _is_port_open:
		_settlers_help.text += BUILD_HELP
	_soldiers_panel.show_help(not _ship_panel.visible)
	if _settlers_count > 1:
		_settlers_help.text = "%d unités choisies  ·  %s" % [_settlers_count, _settlers_help.text]
	var is_wanted: bool = (
		_ship_panel.visible or _soldiers_panel.visible
		or (_settlers_panel.visible and not _is_port_open)
	)
	if is_wanted and not _panel.visible:
		_panel.modulate.a = 0.0
		_panel.create_tween().tween_property(_panel, ^"modulate:a", 1.0, FADE_TIME)
	_panel.visible = is_wanted
