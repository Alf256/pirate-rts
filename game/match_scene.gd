class_name MatchScene
extends Node3D
## Affiche la partie d'un joueur à partir de ce que lui envoie son MatchClient.

var _client: MatchClient
var _camera_placed: bool = false

@onready var _camera: MatchCamera = $MatchCamera
@onready var _fleet: FleetDisplay = $FleetDisplay
@onready var _orders: OrderInput = $OrderInput
@onready var _combat: CombatDisplay = $CombatDisplay


## À appeler avant d'ajouter la scène à l'arbre.
func setup(client: MatchClient) -> void:
	_client = client


func _ready() -> void:
	_client.view_received.connect(_on_view_received)
	_client.event_received.connect(_combat.show_event)
	_orders.order_given.connect(_client.send_order)


func _on_view_received(view: PlayerView) -> void:
	_fleet.show_view(view)
	_orders.show_view(view)
	if not _camera_placed and not view.own_ships().is_empty():
		_camera.look_at_map(view.own_ships()[0].position)
		_camera_placed = true
