class_name ShipNode
extends Node3D
## Navire provisoire. Il glisse d'une vue à la suivante, car l'hôte envoie moins
## de vues que l'écran n'affiche d'images.

var _from_position: Vector2
var _from_heading: float
var _to_position: Vector2
var _to_heading: float
var _progress: float = 1.0

@onready var _hull: MeshInstance3D = $Hull
@onready var _bow: MeshInstance3D = $Bow
@onready var _sail: MeshInstance3D = $Sail
@onready var _hull_bar: HullBar = $HullBar


func set_faction(faction: int) -> void:
	var hull_material := StandardMaterial3D.new()
	hull_material.albedo_color = FactionColors.HULL[faction]
	_hull.material_override = hull_material
	_bow.material_override = hull_material
	var sail_material := StandardMaterial3D.new()
	sail_material.albedo_color = FactionColors.SAIL[faction]
	_sail.material_override = sail_material


func show_hull(hull: float) -> void:
	_hull_bar.show_hull(hull)


func place(ship: Ship) -> void:
	show_hull(ship.hull)
	_to_position = ship.position
	_to_heading = ship.heading
	_from_position = _to_position
	_from_heading = _to_heading
	_progress = 1.0
	_show(_to_position, _to_heading)


func follow(ship: Ship) -> void:
	show_hull(ship.hull)
	_from_position = _shown_position()
	_from_heading = _shown_heading()
	_to_position = ship.position
	_to_heading = ship.heading
	_progress = 0.0


func _process(delta: float) -> void:
	if _progress >= 1.0:
		return
	_progress = minf(_progress + delta / Simulation.STEP, 1.0)
	_show(_shown_position(), _shown_heading())


func _shown_position() -> Vector2:
	return _from_position.lerp(_to_position, _progress)


func _shown_heading() -> float:
	return lerp_angle(_from_heading, _to_heading, _progress)


func _show(map_position: Vector2, heading: float) -> void:
	position = MapSpace.to_scene(map_position)
	rotation.y = MapSpace.to_yaw(heading)
