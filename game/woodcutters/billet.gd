class_name Billet
extends Node3D
## Une bille de bois : son écorce et ses deux bouts clairs, couchée le long de son axe Y.

const BARK := Color(0.36, 0.25, 0.16)
const HEART := Color(0.86, 0.68, 0.42)
const CAP: float = 0.012


static func create(radius: float, length: float) -> Billet:
	var billet := Billet.new()
	billet._add(radius, length, 0.0, BARK)
	for side: float in [-0.5, 0.5]:
		billet._add(radius * 0.92, CAP, side * (length + CAP * 0.5), HEART)
	return billet


func _add(radius: float, length: float, height: float, color: Color) -> void:
	var shape := CylinderMesh.new()
	shape.top_radius = radius
	shape.bottom_radius = radius
	shape.height = length
	shape.radial_segments = 10
	shape.rings = 1
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.95
	shape.material = paint
	var piece := MeshInstance3D.new()
	piece.mesh = shape
	piece.position.y = height
	add_child(piece)
