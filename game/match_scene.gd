class_name MatchScene
extends Node3D
## Affiche la partie d'un joueur à partir de ce que lui envoie son MatchClient.

var _client: MatchClient
var _map: SeaMap
var _camera_placed: bool = false

@onready var _camera: MatchCamera = $MatchCamera
@onready var _fleet: FleetDisplay = $FleetDisplay
@onready var _orders: OrderInput = $OrderInput
@onready var _sun: DirectionalLight3D = $Sun
@onready var _sea: Sea = $Sea
@onready var _map_display: MapDisplay = $MapDisplay
@onready var _deposits: DepositDisplay = $DepositDisplay
@onready var _wildlife: Wildlife = $Wildlife
@onready var _selection: Selection = $Interface/Selection
@onready var _ports: PortDisplay = $PortDisplay
@onready var _port_panel: PortPanel = $Interface/PortPanel
@onready var _settlers: SettlersDisplay = $SettlersDisplay
@onready var _settlers_panel: SettlersPanel = $Interface/SettlersPanel
@onready var _loading_menu: LoadingMenu = $Interface/LoadingMenu
@onready var _ship_panel: ShipPanel = $Interface/ShipPanel
@onready var _ship_name: ShipNameEditor = $Interface/ShipNameEditor
@onready var _port_sites: PortSiteDisplay = $PortSiteDisplay
@onready var _voyages: VoyagePanel = $Interface/VoyagePanel
@onready var _voyage_markers: VoyageMarkers = $VoyageMarkers
@onready var _score: ScorePanel = $Interface/ScorePanel
@onready var _combat: CombatDisplay = $CombatDisplay
@onready var _storms: StormDisplay = $StormDisplay
@onready var _fog: FogDisplay = $FogDisplay
@onready var _minimap: Minimap = $Interface/Minimap


## À appeler avant d'ajouter la scène à l'arbre.
func setup(client: MatchClient, map: SeaMap) -> void:
	_client = client
	_map = map


func _ready() -> void:
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		# Sans Vulkan, une lumière avec ombres brûle les couleurs claires.
		_sun.shadow_enabled = false
	_map_display.show_map(_map)
	_sea.show_shore(_map_display.shore)
	_deposits.show_deposits(_map, _map_display.ground_height)
	_settlers.setup(_map_display.ground_height)
	_wildlife.show_wildlife(_map, _map_display.ground_height)
	_ports.setup(_map, _map_display.ground_height)
	_camera.limit_to(_map.bounds)
	_selection.setup(_fleet)
	_fog.setup(_fleet)
	_minimap.setup(_map, _camera, _fog)
	_minimap.looked_at.connect(_camera.look_at_map)
	_minimap.destination_chosen.connect(_orders.move_selected_to)
	_selection.changed.connect(_orders.set_selected)
	_selection.changed.connect(_ship_panel.set_selected)
	_selection.changed.connect(_ship_name.set_selected)
	_client.view_received.connect(_on_view_received)
	_client.event_received.connect(_combat.show_event)
	_client.event_received.connect(_score.show_event)
	_client.order_rejected.connect(_score.show_notice)
	_orders.order_given.connect(_client.send_order)
	_orders.loading_requested.connect(_loading_menu.open)
	_loading_menu.order_given.connect(_client.send_order)
	_port_panel.order_given.connect(_client.send_order)
	_ship_name.order_given.connect(_client.send_order)
	_port_panel.selected.connect(_ports.show_selected)
	_port_panel.selected.connect(_deposits.show_selected)
	_port_panel.selected.connect(_settlers_panel.show_selected)
	_settlers_panel.order_given.connect(_client.send_order)
	_voyages.order_given.connect(_client.send_order)
	_voyages.shown_on_map.connect(_camera.look_at_map)


func _on_view_received(view: PlayerView) -> void:
	_fleet.show_view(view)
	_ports.show_view(view)
	_deposits.show_view(view)
	_port_panel.show_view(view)
	_settlers.show_view(view)
	_settlers_panel.show_view(view)
	_loading_menu.show_view(view)
	_ship_panel.show_view(view)
	_ship_name.show_view(view)
	_port_sites.show_view(view)
	_score.show_view(view)
	_voyages.show_view(view)
	_voyage_markers.show_view(view)
	_storms.show_view(view)
	_fog.show_view(view)
	_minimap.show_view(view)
	_selection.show_view(view)
	_orders.show_view(view)
	if not _camera_placed and not view.own_ships().is_empty():
		_camera.look_at_map(view.own_ships()[0].position)
		_camera_placed = true
