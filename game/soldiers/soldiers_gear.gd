class_name SoldiersGear
extends RefCounted
## Ce qui distingue les unités spéciales en attendant leurs modèles (#203) : un petit
## canon, des piques, des barils. L'avant est vers +X, dans les unités du modèle.

const WOOD: Color = Color(0.45, 0.29, 0.16)
const IRON: Color = Color(0.2, 0.21, 0.24)
const STEEL: Color = Color(0.75, 0.78, 0.82)
const PIKE_LENGTH: float = 3.2


static func cannon() -> Node3D:
	var gun := Node3D.new()
	gun.add_child(_cylinder(0.17, 1.5, Vector3(0.35, 0.52, 0.0), Vector3(0, 0, -PI / 2.0 + 0.08), IRON))
	gun.add_child(_cylinder(0.1, 1.1, Vector3(-0.5, 0.28, 0.0), Vector3(0, 0, -PI / 2.0 + 0.35), WOOD))
	for side: float in [-0.42, 0.42]:
		gun.add_child(_cylinder(0.42, 0.1, Vector3(0.1, 0.42, side), Vector3(PI / 2.0, 0, 0), WOOD))
	return gun


## Tenue debout, à droite de l'homme.
static func pike() -> Node3D:
	var pike := Node3D.new()
	pike.add_child(_cylinder(0.035, PIKE_LENGTH, Vector3(0.12, PIKE_LENGTH / 2.0, 0.24), Vector3(0, 0, -0.08), WOOD))
	pike.add_child(_cylinder(0.05, 0.35, Vector3(0.25, PIKE_LENGTH + 0.15, 0.24), Vector3(0, 0, -0.08), STEEL, 0.0))
	return pike


static func barrel() -> Node3D:
	var barrel := Node3D.new()
	barrel.add_child(_cylinder(0.3, 0.75, Vector3(0, 0.38, 0), Vector3.ZERO, WOOD))
	for height: float in [0.16, 0.6]:
		barrel.add_child(_cylinder(0.32, 0.07, Vector3(0, height, 0), Vector3.ZERO, IRON))
	return barrel


static func _cylinder(
	radius: float, length: float, place: Vector3, turn: Vector3, color: Color, tip: float = radius
) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = radius
	mesh.top_radius = tip
	mesh.height = length
	mesh.radial_segments = 12
	mesh.rings = 1
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = material
	part.position = place
	part.rotation = turn
	return part
