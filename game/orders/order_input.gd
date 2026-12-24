class_name OrderInput
extends Node3D
## Clic droit sur la carte : les navires sélectionnés s'y rendent.

signal order_given(order: Order)

var _selected_ids: Array[int] = []

@onready var _marker: MeshInstance3D = $Marker


func set_selected(ship_ids: Array[int]) -> void:
	_selected_ids = ship_ids


## Le repère montre où va le premier navire sélectionné, au centre du groupe.
func show_view(view: PlayerView) -> void:
	_marker.visible = false
	for ship_id: int in _selected_ids:
		var ship: Ship = view.ships.get(ship_id)
		if ship != null and ship.has_destination:
			_marker.visible = true
			_marker.position = MapSpace.to_scene(ship.destination)
			return


func _unhandled_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_RIGHT:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or _selected_ids.is_empty():
		return
	var point: Variant = MapSpace.under_pointer(camera, click.position)
	if point != null:
		order_given.emit(MovementSystem.move_order(_selected_ids, point as Vector2))
