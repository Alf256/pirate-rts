class_name ShovelMesh
extends RefCounted
## Donne une pelle au maillage d'un soldat le temps qu'il creuse. Elle suit ses mains :
## `soldiers.gdshader` la bouge comme un fusil, sous le numéro `LIMB`.

## Numéro du membre dans `soldiers.gdshader`, et ceux dont elle prend le bois et le métal.
const LIMB: int = 13
const GUN: int = 6
## Axe d'une arme à l'épaule, et taille d'un modèle, comme dans le shader.
const BUTT := Vector3(0.172, 0.522, 0.128)
const AXIS := Vector3(-0.416, 0.909, 0.0)
const HEIGHT: float = 2.9
## Le long du manche, en part de la taille d'un homme.
const HANDLE: float = 0.5
const TIP: float = 0.7

static var _with_shovel: Dictionary[Mesh, ArrayMesh] = {}


## Le même soldat, une pelle en plus. Partagé entre tous ceux qui ont ce maillage.
static func of(body: Mesh) -> ArrayMesh:
	if not _with_shovel.has(body):
		var both: ArrayMesh = body.duplicate()
		both.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _shovel(body))
		_with_shovel[body] = both
	return _with_shovel[body]


static func _shovel(body: Mesh) -> Array:
	var paint: PackedVector2Array = _paint_of(body)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_box(tool, 0.0, HANDLE, Vector2(0.012, 0.012), Vector2(0.012, 0.012), paint[0])
	_add_box(tool, -0.012, 0.012, Vector2(0.012, 0.045), Vector2(0.012, 0.045), paint[0])
	_add_box(tool, HANDLE - 0.01, TIP, Vector2(0.01, 0.085), Vector2(0.004, 0.055), paint[1])
	return tool.commit_to_arrays()


## Un morceau du manche ou le fer, entre deux distances le long de l'axe. `start` et `end` :
## demi-épaisseur et demi-largeur à chaque bout.
static func _add_box(
	tool: SurfaceTool, from: float, to: float, start: Vector2, end: Vector2, paint: Vector2
) -> void:
	var side: Vector3 = AXIS.cross(Vector3.BACK).normalized()
	var corners: PackedVector3Array = []
	for half: Vector3 in [Vector3(from, start.x, start.y), Vector3(to, end.x, end.y)]:
		for turn: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			corners.append((
				BUTT + AXIS * half.x + side * half.y * turn.x + Vector3.BACK * half.z * turn.y
			) * HEIGHT)
	var middle: Vector3 = (corners[0] + corners[2] + corners[4] + corners[6]) / 4.0
	for face: Array in [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
		var normal: Vector3 = (corners[face[1]] - corners[face[0]]).cross(
			corners[face[2]] - corners[face[0]]
		).normalized()
		if normal.dot(corners[face[0]] - middle) < 0.0:
			normal = -normal
		for step: int in [0, 1, 2, 0, 2, 3]:
			tool.set_normal(normal)
			tool.set_uv(paint)
			tool.set_uv2(Vector2(1.0, LIMB + 0.5))
			tool.add_vertex(corners[face[step]])


## Où prendre la couleur du bois et du métal dans l'image du modèle : la crosse et le canon de son
## fusil. Un homme sans fusil a l'un et l'autre de ce qu'il tient.
static func _paint_of(body: Mesh) -> PackedVector2Array:
	var arrays: Array = body.surface_get_arrays(0)
	var limbs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV2]
	var paints: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var wood: int = 0
	var metal: int = 0
	var low: float = INF
	var high: float = -INF
	for index: int in limbs.size():
		var along: float = limbs[index].y - GUN
		if along < 0.0 or along >= 1.0:
			continue
		if along < low:
			low = along
			wood = index
		if along > high:
			high = along
			metal = index
	return [paints[wood], paints[metal]]
