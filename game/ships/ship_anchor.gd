class_name ShipAnchor
extends Node3D
## Ancre d'un navire, au bout de son câble, sous le bossoir de bâbord. Elle descend tout
## droit le long de la coque, sous l'eau, puis remonte. Se pose sur le modèle, dans ses unités.

const IRON: Color = Color(0.14, 0.14, 0.16)
const ROPE: Color = Color(0.36, 0.28, 0.17)
## Sous l'eau, dans les unités du modèle : le fond ne se voit pas.
const DEPTH: float = 7.0
const ROPE_WIDTH: float = 0.09

## Place du bossoir, en part de l'avant de la coque, et tranche de coque où le chercher.
const BOW: float = 0.72
const BOW_SLICE: float = 0.7

static var _bowers: Dictionary[Mesh, Vector3] = {}

var _anchor := Node3D.new()
var _rope := MeshInstance3D.new()
var _bower: Vector3


## Bossoir de bâbord : sur la muraille, près de l'étrave.
static func bower_of(model: Node3D) -> Vector3:
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if not ShipModels.HULLS.has(part.name):
			continue
		if not _bowers.has(part.mesh):
			_bowers[part.mesh] = _find_bower(part.mesh)
		return part.transform * _bowers[part.mesh]
	return Vector3.ZERO


static func _find_bower(hull: Mesh) -> Vector3:
	var box: AABB = hull.get_aabb()
	var place := Vector3(box.end.x * BOW, 0.0, 0.0)
	var top: float = 0.0
	for surface: int in hull.get_surface_count():
		for point: Vector3 in hull.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			if absf(point.x - place.x) < BOW_SLICE and point.y > 0.0:
				place.z = minf(place.z, point.z)
				top = maxf(top, point.y)
	place.y = top * 0.7
	place.z -= 0.15
	return place


static func create(bower: Vector3) -> ShipAnchor:
	var made := ShipAnchor.new()
	made._bower = bower
	return made


func _init() -> void:
	var iron := StandardMaterial3D.new()
	iron.albedo_color = IRON
	iron.roughness = 0.7
	_add_bar(iron, Vector3(0.16, 1.9, 0.16), Vector3(0.0, -0.95, 0.0), 0.0)
	_add_bar(iron, Vector3(0.16, 0.16, 1.2), Vector3(0.0, -0.3, 0.0), 0.0)
	for side: float in [-1.0, 1.0]:
		_add_bar(iron, Vector3(0.85, 0.18, 0.18), Vector3(side * 0.36, -1.72, 0.0), side * 0.55)
	add_child(_anchor)
	var mesh := CylinderMesh.new()
	mesh.top_radius = ROPE_WIDTH
	mesh.bottom_radius = ROPE_WIDTH
	mesh.height = 1.0
	mesh.radial_segments = 6
	_rope.mesh = mesh
	var hemp := StandardMaterial3D.new()
	hemp.albedo_color = ROPE
	hemp.roughness = 1.0
	_rope.material_override = hemp
	add_child(_rope)
	hide()


func _add_bar(material: Material, size: Vector3, place: Vector3, tilt: float) -> void:
	var box := BoxMesh.new()
	box.size = size
	var bar := MeshInstance3D.new()
	bar.mesh = box
	bar.material_override = material
	bar.position = place
	bar.rotation.z = tilt
	_anchor.add_child(bar)


## De 0, à poste, à 1, au fond.
func show_share(share: float) -> void:
	visible = share > 0.01
	var end: Vector3 = _bower + Vector3.DOWN * DEPTH * share
	_anchor.position = end
	if share <= 0.01:
		return
	var way: Vector3 = _bower - end
	var up: Vector3 = way.normalized()
	var side: Vector3 = up.cross(Vector3.BACK).normalized()
	_rope.transform = Transform3D(
		Basis(side, way, side.cross(up)), (_bower + end) / 2.0
	)
