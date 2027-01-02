class_name HideRoll
extends Node3D
## La peau d'une bête : tendue entre elle et celui qui l'enroule, puis roulée et ficelée.

const INSIDE := Color(0.86, 0.74, 0.58)
const TWINE := Color(0.66, 0.52, 0.32)
const RADIUS: float = 0.068
const LENGTH: float = 0.4
## Où sont les deux ficelles, de part et d'autre du milieu.
const TWINE_PLACE: float = 0.11
const SHEET_WIDTH: float = 0.36

var _roll := Node3D.new()
var _ropes: Array[MeshInstance3D] = []
var _sheet: MeshInstance3D


static func create(fur: Color) -> HideRoll:
	var hide_roll := HideRoll.new()
	hide_roll.top_level = true
	hide_roll.add_child(hide_roll._roll)
	hide_roll._roll.add_child(_rod(RADIUS, LENGTH, fur))
	hide_roll._roll.add_child(_rod(RADIUS * 0.74, LENGTH + 0.004, INSIDE))
	for side: float in [-TWINE_PLACE, TWINE_PLACE]:
		var rope: MeshInstance3D = _rod(RADIUS + 0.005, 0.03, TWINE)
		rope.position.y = side
		hide_roll._ropes.append(rope)
		hide_roll._roll.add_child(rope)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	var paint: StandardMaterial3D = _paint(INSIDE)
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	plane.material = paint
	hide_roll._sheet = MeshInstance3D.new()
	hide_roll._sheet.mesh = plane
	hide_roll.add_child(hide_roll._sheet)
	return hide_roll


## La part déjà enroulée, de 0 à 1. `place` : le rouleau. `from` : d'où la peau se détache.
func wind(share: float, place: Transform3D, from: Vector3) -> void:
	_roll.visible = share > 0.02
	_roll.global_transform = place * Transform3D(
		Basis.from_scale(Vector3(0.3 + 0.7 * share, 0.75 + 0.25 * share, 0.3 + 0.7 * share))
	)
	for rope: MeshInstance3D in _ropes:
		rope.visible = share >= 1.0
	var along: Vector3 = place.origin - from
	_sheet.visible = _roll.visible and share < 1.0 and along.length() > 0.05
	if _sheet.visible:
		var across: Vector3 = along.cross(Vector3.UP).normalized()
		var top: Vector3 = across.cross(along).normalized()
		_sheet.global_transform = Transform3D(
			Basis(along, top, across * SHEET_WIDTH), (from + place.origin) * 0.5
		)


## Roulée, on l'emporte.
func carry(place: Transform3D) -> void:
	wind(1.0, place, place.origin)


static func _rod(radius: float, length: float, color: Color) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = length
	shape.radial_segments = 10
	shape.rings = 1
	shape.material = _paint(color)
	var rod := MeshInstance3D.new()
	rod.mesh = shape
	return rod


static func _paint(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.95
	return paint
