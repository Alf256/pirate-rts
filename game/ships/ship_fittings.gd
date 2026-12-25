class_name ShipFittings
extends Node3D
## Modules visibles sur un navire : les voiles renforcées ajoutent un grand foc à la
## proue. Se pose sur le modèle et se balance avec lui.

## Coins du foc : bout du beaupré, mât de misaine, pont. Dans les unités du modèle.
const JIBS: Dictionary[int, Array] = {
	ShipType.FRIGATE: [Vector3(6.6, 2.4, 0.0), Vector3(3.2, 7.6, 0.0), Vector3(3.6, 2.6, 0.0)],
	ShipType.GALLEON: [Vector3(7.2, 3.6, 0.0), Vector3(3.6, 9.4, 0.0), Vector3(4.2, 3.4, 0.0)],
	ShipType.BRIG: [Vector3(7.4, 3.2, 0.0), Vector3(3.6, 8.6, 0.0), Vector3(4.0, 3.0, 0.0)],
}
const MERCHANT_COLOR: Color = Color(0.93, 0.87, 0.72)
const PIRATE_COLOR: Color = Color(0.55, 0.12, 0.1)
## Creux de la toile gonflée, et nombre de bandes qui l'arrondissent.
const BELLY: float = 0.55
const STRIPS: int = 6

var _jib := MeshInstance3D.new()


func _init() -> void:
	add_child(_jib)


static func create(type: int, faction: int) -> ShipFittings:
	var fittings := ShipFittings.new()
	fittings._jib.mesh = _sail(JIBS[type])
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


static func _sail(corners: Array) -> ArrayMesh:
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


static func _add(tool: SurfaceTool, corners: Array, places: Array) -> void:
	for place: Array in places:
		var a: float = float(place[0]) / STRIPS
		var b: float = float(place[1]) / STRIPS
		var c: float = 1.0 - a - b
		var point: Vector3 = corners[0] * a + corners[1] * b + corners[2] * c
		tool.add_vertex(point + Vector3.BACK * BELLY * 27.0 * a * b * c)
