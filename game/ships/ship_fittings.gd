class_name ShipFittings
extends Node3D
## Modules visibles sur un navire : les voiles renforcées ajoutent une grande voile à trois
## coins, là où `ship_plans.js` lui a trouvé de la place. Se pose sur le modèle et se balance avec lui.

const MERCHANT_COLOR: Color = Color(0.93, 0.87, 0.72)
const PIRATE_COLOR: Color = Color(0.55, 0.12, 0.1)
## Creux de la toile gonflée, et nombre de bandes qui l'arrondissent.
const BELLY: float = 0.55
const STRIPS: int = 6

var _jib := MeshInstance3D.new()
var _head: Vector3


func _init() -> void:
	add_child(_jib)


## `model` : navire tout juste créé, qui porte les coins de cette voile.
static func create(model: Node3D, faction: int) -> ShipFittings:
	var fittings := ShipFittings.new()
	fittings._jib.mesh = _sail(ShipModels.places(model, "jib"))
	for corner: Vector3 in ShipModels.places(model, "jib"):
		if fittings._head == Vector3.ZERO or corner.y > fittings._head.y:
			fittings._head = corner
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = MERCHANT_COLOR if Faction.is_merchant(faction) else PIRATE_COLOR
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	cloth.roughness = 1.0
	fittings._jib.material_override = cloth
	fittings._jib.name = "Jib"
	fittings._jib.hide()
	return fittings


func show_modules(modules: Array[int]) -> void:
	_jib.visible = _jib.mesh != null and ShipModule.REINFORCED_SAILS in modules


## Voiles repliées, de 0 à 1 : la sienne se range contre son point le plus haut.
func furl(share: float) -> void:
	var size: float = maxf(1.0 - share, 0.02)
	_jib.transform = Transform3D(Basis.from_scale(Vector3.ONE * size), _head * (1.0 - size))


static func _sail(corners: PackedVector3Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for row: int in STRIPS:
		for column: int in STRIPS - row:
			_add(tool, corners, [[row, column], [row + 1, column], [row, column + 1]])
			if column < STRIPS - row - 1:
				_add(tool, corners, [[row + 1, column], [row + 1, column + 1], [row, column + 1]])
	tool.generate_normals()
	return tool.commit()


static func _add(tool: SurfaceTool, corners: PackedVector3Array, places: Array) -> void:
	for place: Array in places:
		var a: float = float(place[0]) / STRIPS
		var b: float = float(place[1]) / STRIPS
		var c: float = 1.0 - a - b
		var point: Vector3 = corners[0] * a + corners[1] * b + corners[2] * c
		tool.add_vertex(point + Vector3.BACK * BELLY * 27.0 * a * b * c)
