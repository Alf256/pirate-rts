class_name ControlBar
extends PanelContainer
## Barre du bas : les actions possibles à gauche, ce qui est sélectionné au centre,
## la minimap à droite. Montre un port ou des navires, jamais les deux.

signal order_given(order: Order)
signal port_selected(port_id: int)

@onready var minimap: Minimap = %Minimap
@onready var _port_panel: PortPanel = %PortPanel
@onready var _port_actions: PortActions = %PortActions
@onready var _settlers_panel: SettlersPanel = %SettlersPanel
@onready var _ship_panel: ShipPanel = %ShipPanel
@onready var _ship_help: ShipHelp = %ShipHelp
@onready var _hint: Label = %Hint


func _ready() -> void:
	_port_panel.selected.connect(_on_port_selected)
	_settlers_panel.builder_changed.connect(_port_actions.set_builder)
	_port_actions.order_given.connect(order_given.emit)
	_settlers_panel.order_given.connect(order_given.emit)
	_ship_panel.order_given.connect(order_given.emit)


func show_view(view: PlayerView) -> void:
	_port_panel.show_view(view)
	_settlers_panel.show_view(view)
	_port_actions.show_view(view)
	_ship_panel.show_view(view)
	_ship_help.show_view(view)
	minimap.show_view(view)
	_refresh_hint()


func set_selected(ship_ids: Array[int]) -> void:
	if not ship_ids.is_empty():
		_port_panel.select(0)
	_ship_panel.set_selected(ship_ids)
	_ship_help.set_selected(ship_ids)
	_refresh_hint()


func _on_port_selected(port_id: int) -> void:
	_settlers_panel.show_selected(port_id)
	_port_actions.show_selected(port_id)
	port_selected.emit(port_id)
	_refresh_hint()


func _refresh_hint() -> void:
	_hint.visible = not _port_actions.visible and not _ship_panel.visible
