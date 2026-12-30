class_name TreeParts
extends RefCounted
## Un arbre en morceaux : son tronc, et ses branches en quelques paquets que la hache détache l'un
## après l'autre.

const BUNCHES: int = 7
## Moins de pièces que cela dans la ramure : une palme se partage autour du tronc.
const FEW: int = BUNCHES * 2
## Une pièce plantée plus bas appartient au tronc, dans le repère du modèle.
const GROUND: float = 0.05
## Deux points plus proches sont le même.
const WELD: float = 0.002
## Un palétuvier n'a que des racines : son tronc va au moins jusqu'à cette part de l'arbre.
const SHORTEST: float = 0.6
## La hache frappe sous cette hauteur.
const STRIKE: float = 0.4

static var _known: Dictionary[Mesh, TreeParts] = {}

var trunk: ArrayMesh
## De la plus basse à la plus haute.
var bunches: Array[ArrayMesh] = []
## Hauteur et rayon du tronc, dans le repère du modèle.
var height: float = 0.0
var radius: float = 0.0


static func of(tree: Mesh) -> TreeParts:
	if not _known.has(tree):
		_known[tree] = TreeParts.new(tree)
	return _known[tree]


func _init(tree: Mesh) -> void:
	var arrays: Array = tree.surface_get_arrays(0)
	var spots: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var pieces: Dictionary[int, PackedInt32Array] = _pieces_of(spots, order)
	var boxes: Dictionary[int, AABB] = {}
	for piece: int in pieces:
		var box := AABB(spots[pieces[piece][0]], Vector3.ZERO)
		for corner: int in pieces[piece]:
			box = box.expand(spots[corner])
		boxes[piece] = box
	var wood: PackedInt32Array = []
	var leaves: Array[int] = []
	for piece: int in pieces:
		if boxes[piece].position.y < GROUND:
			wood.append_array(pieces[piece])
			height = maxf(height, boxes[piece].end.y)
		else:
			leaves.append(piece)
	height = maxf(height, tree.get_aabb().end.y * SHORTEST)
	radius = _girth(spots, wood)
	if wood.is_empty() or leaves.is_empty():
		return
	trunk = _mesh_of(arrays, wood)
	for bunch: PackedInt32Array in _share_out(spots, pieces, boxes, leaves):
		if not bunch.is_empty():
			bunches.append(_mesh_of(arrays, bunch))


## Faux si le modèle est d'un seul tenant : on ne peut pas l'ébrancher.
func can_be_limbed() -> bool:
	return not bunches.is_empty()


## Les sommets de chaque pièce d'un seul tenant, trois par face.
static func _pieces_of(
	spots: PackedVector3Array, order: PackedInt32Array
) -> Dictionary[int, PackedInt32Array]:
	var firsts: Dictionary[Vector3, int] = {}
	var chiefs: PackedInt32Array = []
	for index: int in spots.size():
		chiefs.append(firsts.get_or_add(spots[index].snapped(Vector3.ONE * WELD), index))
	for corner: int in range(0, order.size(), 3):
		var chief: int = _chief(chiefs, order[corner])
		chiefs[_chief(chiefs, order[corner + 1])] = chief
		chiefs[_chief(chiefs, order[corner + 2])] = chief
	var pieces: Dictionary[int, PackedInt32Array] = {}
	for corner: int in order:
		var chief: int = _chief(chiefs, corner)
		if not pieces.has(chief):
			pieces[chief] = PackedInt32Array()
		pieces[chief].append(corner)
	return pieces


static func _chief(chiefs: PackedInt32Array, index: int) -> int:
	while chiefs[index] != index:
		index = chiefs[index]
	return index


static func _share_out(
	spots: PackedVector3Array, pieces: Dictionary[int, PackedInt32Array],
	boxes: Dictionary[int, AABB], leaves: Array[int]
) -> Array[PackedInt32Array]:
	var shares: Array[PackedInt32Array] = []
	for _bunch: int in BUNCHES:
		shares.append(PackedInt32Array())
	if leaves.size() >= FEW:
		leaves.sort_custom(func(one: int, other: int) -> bool:
			return boxes[one].get_center().y < boxes[other].get_center().y)
		for index: int in leaves.size():
			shares[index * BUNCHES / leaves.size()].append_array(pieces[leaves[index]])
		return shares
	var crown: AABB = boxes[leaves[0]]
	for piece: int in leaves:
		crown = crown.merge(boxes[piece])
	var heart: Vector3 = crown.get_center()
	for piece: int in leaves:
		var corners: PackedInt32Array = pieces[piece]
		for corner: int in range(0, corners.size(), 3):
			var face: PackedInt32Array = corners.slice(corner, corner + 3)
			var middle: Vector3 = (spots[face[0]] + spots[face[1]] + spots[face[2]]) / 3.0 - heart
			var turn: float = fposmod(atan2(middle.z, middle.x), TAU) / TAU
			shares[mini(int(turn * BUNCHES), BUNCHES - 1)].append_array(face)
	return shares


## Rayon moyen du bois là où l'on frappe.
static func _girth(spots: PackedVector3Array, wood: PackedInt32Array) -> float:
	var sum: float = 0.0
	var count: int = 0
	for corner: int in wood:
		if spots[corner].y < STRIKE:
			sum += Vector2(spots[corner].x, spots[corner].z).length()
			count += 1
	return sum / maxi(count, 1)


## Un maillage qui n'a que ces sommets.
static func _mesh_of(arrays: Array, corners: PackedInt32Array) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: int in corners:
		if arrays[Mesh.ARRAY_NORMAL] != null:
			tool.set_normal((arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)[corner])
		if arrays[Mesh.ARRAY_COLOR] != null:
			tool.set_color((arrays[Mesh.ARRAY_COLOR] as PackedColorArray)[corner])
		if arrays[Mesh.ARRAY_TEX_UV] != null:
			tool.set_uv((arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[corner])
		if arrays[Mesh.ARRAY_TEX_UV2] != null:
			tool.set_uv2((arrays[Mesh.ARRAY_TEX_UV2] as PackedVector2Array)[corner])
		tool.add_vertex((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)[corner])
	tool.index()
	return tool.commit()
