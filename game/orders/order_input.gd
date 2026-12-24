class_name OrderInput
extends Node3D
## Clic droit sur la mer : tous les navires du joueur s'y rendent.

signal order_given(order: Order)

var _own_ship_ids: Array[int] = []

@onready var _marker: MeshInstance3D = $Marker


func show_view(view: PlayerView) -> void:
	_own_ship_ids.clear()
	var sailing: bool = false
	for ship: Ship in view.own_ships():
		_own_ship_ids.append(ship.id)
		if ship.has_destination:
			sailing = true
			_marker.position = MapSpace.to_scene(ship.destination)
	_marker.visible = sailing


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_RIGHT:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var point: Variant = MapSpace.under_pointer(camera, click.position)
	if point != null:
		order_given.emit(MovementSystem.move_order(_own_ship_ids, point as Vector2))
