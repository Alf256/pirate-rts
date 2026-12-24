class_name ShipNode
extends Node3D
## Navire provisoire. Il se place entre les deux vues qui entourent l'heure
## affichée, car l'hôte envoie moins de vues que l'écran n'affiche d'images.


class Sample:
	extends RefCounted
	var time: float
	var position: Vector2
	var heading: float


var _samples: Array[Sample] = []
var _goods := GoodsIcon.new(13.0, 6.0)

@onready var _hull: MeshInstance3D = $Hull
@onready var _bow: MeshInstance3D = $Bow
@onready var _sail: MeshInstance3D = $Sail
@onready var _cargo: Node3D = $Cargo
@onready var _explorer: Node3D = $Explorer
@onready var _hull_bar: HullBar = $HullBar
@onready var _boarding_bar: MeshInstance3D = $BoardingBar
@onready var _repair_label: Label3D = $RepairLabel
@onready var _rescue_label: Label3D = $RescueLabel


func _ready() -> void:
	_cargo.add_child(_goods)


func set_faction(faction: int) -> void:
	_goods.show_faction(faction)
	var hull_material := StandardMaterial3D.new()
	hull_material.albedo_color = FactionColors.HULL[faction]
	_hull.material_override = hull_material
	_bow.material_override = hull_material
	var sail_material := StandardMaterial3D.new()
	sail_material.albedo_color = FactionColors.SAIL[faction]
	_sail.material_override = sail_material


func show_hull(hull: float) -> void:
	_hull_bar.show_hull(hull)


func show_boarding(progress: float) -> void:
	_boarding_bar.visible = progress > 0.0
	_boarding_bar.set_instance_shader_parameter(&"ratio", progress)


func show_repair(is_repairing: bool) -> void:
	_repair_label.visible = is_repairing


## Protégé : inutile de l'attaquer. Ensuite, le texte rappelle que sa capture ne
## rapporte rien.
func show_rescue(ship: Ship) -> void:
	_rescue_label.visible = ship.is_rescue
	_rescue_label.text = "Secours protégé" if ship.is_protected else "Secours"


func show_cargo(has_cargo: bool) -> void:
	_cargo.visible = has_cargo


func show_explorer(has_explorer: bool) -> void:
	_explorer.visible = has_explorer


func add_sample(time: float, ship: Ship) -> void:
	var sample := Sample.new()
	sample.time = time
	sample.position = ship.position
	sample.heading = ship.heading
	_samples.append(sample)


func show_at(time: float) -> void:
	while _samples.size() > 1 and _samples[1].time <= time:
		_samples.pop_front()
	var from: Sample = _samples[0]
	if _samples.size() == 1 or time <= from.time:
		_show(from.position, from.heading)
		return
	var to: Sample = _samples[1]
	var weight: float = inverse_lerp(from.time, to.time, time)
	_show(from.position.lerp(to.position, weight), lerp_angle(from.heading, to.heading, weight))


func _show(map_position: Vector2, heading: float) -> void:
	position = MapSpace.to_scene(map_position)
	rotation.y = MapSpace.to_yaw(heading)
