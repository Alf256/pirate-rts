class_name LimbedTree
extends Node3D
## Un arbre couché que l'on ébranche : ses paquets de branches tombent un à un à côté du tronc,
## puis le tronc devient deux billes. Le bûcheron parti, ce qui reste disparaît.

const SHADER: Shader = preload("res://game/map/limbed_foliage.gdshader")
## Où tombe chaque coup le long du tronc, de la première à la dernière branche, en part de sa
## longueur, puis où finissent les branches.
const FIRST_LIMB: float = 0.62
const LAST_LIMB: float = 0.82
const FIRST_PILE: float = 0.73
const LAST_PILE: float = 1.28
## Où il coupe le tronc en deux, et le milieu de chaque bille.
const SPLIT: float = 0.65
const BILLET: float = 0.4
const SPARE: float = 0.91
const BILLET_LENGTH: float = 0.49
const LONGEST_BILLET: float = 1.2
const THINNEST: float = 0.06
const THICKEST: float = 0.12
## Du tronc au tas de branches.
const ASIDE: float = 0.8
## Couchées, ses feuilles gardent la lumière de cette hauteur.
const LIGHT: float = 1.2
const DROP_TIME: float = 0.9
const REST_TIME: float = 3.0
const FADE_TIME: float = 1.2


class Bunch:
	extends RefCounted
	var piece: MeshInstance3D
	var middle: Vector3
	## Temps passé depuis le dernier coup, ou -1 s'il tient encore au tronc.
	var since: float = -1.0
	var from: Transform3D
	var goal: Vector3


var _parts: TreeParts
var _stand: Transform3D
var _length: float
## Le long du tronc couché, puis vers le tas, sur la carte.
var _along: Vector2
var _aside: Vector2
var _ground: Callable
var _trunk: MeshInstance3D
var _bunches: Array[Bunch] = []


## Reprend un arbre qui vient de tomber, ou renvoie null s'il est d'un seul tenant. `aside` : de
## quel côté tombent les branches. `ground` donne le sol de la scène en un point de la carte.
static func take(fallen: FallingTree, aside: Vector2, ground: Callable) -> LimbedTree:
	var parts: TreeParts = TreeParts.of(fallen.mesh)
	if not parts.can_be_limbed():
		return null
	var tree := LimbedTree.new()
	tree._parts = parts
	tree._stand = fallen.global_transform
	tree._length = parts.height * fallen.global_basis.get_scale().y
	tree._along = MapSpace.to_map(FallingTree.heading(fallen.global_position))
	tree._aside = aside
	tree._ground = ground
	# Un paramètre par arbre, sur sa propre matière : la végétation entière partage l'autre.
	var bark: ShaderMaterial = fallen.material_override.duplicate()
	bark.shader = SHADER
	bark.set_shader_parameter(&"rooted", tree._stand.origin + Vector3.DOWN * LIGHT)
	tree._trunk = tree._show(parts.trunk, bark)
	for mesh: ArrayMesh in parts.bunches:
		var bunch := Bunch.new()
		bunch.piece = tree._show(mesh, bark)
		bunch.middle = mesh.get_aabb().get_center()
		tree._bunches.append(bunch)
	return tree


func bunch_count() -> int:
	return _bunches.size()


func is_hanging(index: int) -> bool:
	return _bunches[index].since < 0.0


## Où frapper pour détacher ce paquet.
func limb(index: int) -> Vector2:
	return _point(lerpf(FIRST_LIMB, LAST_LIMB, _share(index)))


func split_point() -> Vector2:
	return _point(SPLIT)


## Le milieu de la bille qu'il emporte.
func billet_point() -> Vector2:
	return _point(BILLET)


func drop(index: int) -> void:
	var bunch: Bunch = _bunches[index]
	if bunch.since >= 0.0:
		return
	bunch.since = 0.0
	bunch.from = bunch.piece.transform
	bunch.goal = ground_at(
		_point(lerpf(FIRST_PILE, LAST_PILE, _share(index))) + _aside * (ASIDE + 0.12 * (index % 3))
	) + Vector3.UP * 0.16


## Le tronc devient deux billes. Renvoie celle qu'il emporte, posée dans la scène.
func split() -> Billet:
	_trunk.visible = false
	var radius: float = clampf(_parts.radius * _stand.basis.get_scale().y * 0.8, THINNEST, THICKEST)
	var length: float = minf(_length * BILLET_LENGTH, LONGEST_BILLET)
	var spare: Billet = Billet.create(radius * 0.95, length)
	add_child(spare)
	spare.transform = _lying(SPARE, radius)
	var taken: Billet = Billet.create(radius, length)
	taken.transform = _lying(BILLET, radius)
	return taken


## Ce qui reste disparaît peu à peu.
func leave() -> void:
	var tween: Tween = create_tween()
	tween.tween_interval(REST_TIME)
	tween.tween_method(_shrink, 1.0, 0.01, FADE_TIME)
	tween.tween_callback(queue_free)


func _process(delta: float) -> void:
	for bunch: Bunch in _bunches:
		if bunch.since < 0.0 or bunch.since >= DROP_TIME:
			continue
		bunch.since += delta
		# Il roule de l'autre côté du tronc et s'y tasse.
		var share: float = smoothstep(0.0, DROP_TIME, bunch.since)
		var middle: Vector3 = bunch.from * bunch.middle
		var spin := Basis(MapSpace.to_scene(_along).normalized(), share * 0.9) * Basis.from_scale(
			Vector3(1.0, 1.0 - 0.35 * share, 1.0)
		)
		var place: Vector3 = middle.lerp(bunch.goal, share) + Vector3.UP * sin(share * PI) * 0.12
		bunch.piece.transform = Transform3D(spin, place) * Transform3D(Basis.IDENTITY, -middle) * bunch.from


func _shrink(share: float) -> void:
	var root: Vector3 = ground_at(_point(SPARE))
	transform = Transform3D(Basis.from_scale(Vector3.ONE * share), root * (1.0 - share))


func _show(mesh: Mesh, material: Material) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = material
	piece.transform = _stand
	add_child(piece)
	return piece


func _share(index: int) -> float:
	return index / maxf(_bunches.size() - 1.0, 1.0)


func _point(share: float) -> Vector2:
	return MapSpace.to_map(_stand.origin) + _along * _length * share


func _lying(share: float, radius: float) -> Transform3D:
	var half: float = BILLET_LENGTH * 0.5
	var from: Vector3 = ground_at(_point(share - half))
	var to: Vector3 = ground_at(_point(share + half))
	var up: Vector3 = (to - from).normalized()
	var side: Vector3 = up.cross(Vector3.UP).normalized()
	return Transform3D(Basis(side, up, side.cross(up)), (from + to) * 0.5 + Vector3.UP * radius)


func ground_at(place: Vector2) -> Vector3:
	return _ground.call(place)
