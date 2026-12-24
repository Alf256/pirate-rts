class_name OrderInput
extends Node3D
## Clic droit : tous les navires du joueur attaquent l'ennemi visé, ou se rendent
## à cet endroit de la mer.

signal order_given(order: Order)

## Un clic à cette distance du milieu d'un navire le désigne.
const PICK_RADIUS: float = 5.0
const SHIP_MIDDLE: Vector3 = Vector3(0.0, 2.5, 0.0)

var _own_ship_ids: Array[int] = []
var _enemy_positions: Dictionary[int, Vector2] = {}

@onready var _marker: MeshInstance3D = $Marker


func show_view(view: PlayerView) -> void:
	_own_ship_ids.clear()
	_enemy_positions.clear()
	for ship: Ship in view.ships.values():
		if ship.owner_id != view.player_id:
			_enemy_positions[ship.id] = ship.position
	var sailing: bool = false
	for ship: Ship in view.own_ships():
		_own_ship_ids.append(ship.id)
		if ship.has_destination:
			sailing = true
			# Pendant une attaque, la destination change sans cesse : on montre la cible.
			_marker.position = MapSpace.to_scene(
				_enemy_positions.get(ship.attack_target_id, ship.destination) as Vector2
			)
	_marker.visible = sailing


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_RIGHT:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var enemy_id: int = _enemy_under_pointer(camera, click.position)
	if enemy_id != 0:
		order_given.emit(AttackSystem.attack_order(_own_ship_ids, enemy_id))
		return
	var point: Variant = MapSpace.under_pointer(camera, click.position)
	if point != null:
		order_given.emit(MovementSystem.move_order(_own_ship_ids, point as Vector2))


## Navire ennemi le plus proche du pointeur, ou 0.
func _enemy_under_pointer(camera: Camera3D, screen_position: Vector2) -> int:
	var origin: Vector3 = camera.project_ray_origin(screen_position)
	var direction: Vector3 = camera.project_ray_normal(screen_position)
	var picked: int = 0
	var picked_distance: float = PICK_RADIUS
	for ship_id: int in _enemy_positions:
		var middle: Vector3 = MapSpace.to_scene(_enemy_positions[ship_id]) + SHIP_MIDDLE
		var distance: float = (middle - origin).cross(direction).length()
		if distance <= picked_distance:
			picked = ship_id
			picked_distance = distance
	return picked
