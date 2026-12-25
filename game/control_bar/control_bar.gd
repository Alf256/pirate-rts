class_name ControlBar
extends MarginContainer
## Bas de l'écran : la minimap à droite et, dès qu'un port ou des navires sont
## sélectionnés, un petit panneau à gauche. Jamais les deux à la fois.

signal order_given(order: Order)
signal port_selected(port_id: int)
## Le joueur doit choisir où ces colons bâtiront.
signal place_wanted(building: int, settlers_id: int)
## 0 : aucune unité de colons choisie.
signal settlers_chosen(settlers_id: int)

const FADE_TIME: float = 0.2

var _view: PlayerView

@onready var minimap: Minimap = %Minimap
@onready var _port_panel: PortPanel = %PortPanel
@onready var _port_actions: PortActions = %PortActions
@onready var _settlers_panel: SettlersPanel = %SettlersPanel
@onready var _settlers_help: Label = %SettlersHelp
@onready var _ship_panel: ShipPanel = %ShipPanel
@onready var _attack_gauges: AttackGauges = %AttackGauges
@onready var _ship_help: ShipHelp = %ShipHelp
@onready var _panel: PanelContainer = %Panel


func _ready() -> void:
	_port_panel.selected.connect(_on_port_selected)
	_settlers_panel.builder_changed.connect(_port_actions.set_builder)
	_settlers_panel.chosen_changed.connect(settlers_chosen.emit)
	_port_panel.order_given.connect(order_given.emit)
	_port_actions.order_given.connect(order_given.emit)
	_port_actions.place_wanted.connect(place_wanted.emit)
	_settlers_panel.order_given.connect(order_given.emit)
	_ship_panel.order_given.connect(order_given.emit)


func show_view(view: PlayerView) -> void:
	_view = view
	_port_panel.show_view(view)
	_settlers_panel.show_view(view)
	_port_actions.show_view(view)
	_ship_panel.show_view(view)
	_attack_gauges.show_view(view)
	_ship_help.show_view(view)
	minimap.show_view(view)
	_refresh_panel()


func set_selected(ship_ids: Array[int]) -> void:
	if not ship_ids.is_empty():
		_port_panel.select(0)
	_ship_panel.set_selected(ship_ids)
	_attack_gauges.set_selected(ship_ids)
	_ship_help.set_selected(ship_ids)
	_refresh_panel()


## Montre le port de cette unité, et la choisit.
func select_settlers(settlers_id: int) -> void:
	_port_panel.select(_view.settlers[settlers_id].port_id)
	_settlers_panel.choose(settlers_id)


func _on_port_selected(port_id: int) -> void:
	_settlers_panel.show_selected(port_id)
	_port_actions.show_selected(port_id)
	port_selected.emit(port_id)
	_refresh_panel()


## Rien n'est sélectionné : le panneau disparaît et laisse passer les clics.
func _refresh_panel() -> void:
	var is_wanted: bool = _port_actions.visible or _ship_panel.visible
	if is_wanted and not _panel.visible:
		_panel.modulate.a = 0.0
		_panel.create_tween().tween_property(_panel, ^"modulate:a", 1.0, FADE_TIME)
	_panel.visible = is_wanted
	_settlers_help.visible = _settlers_panel.visible
