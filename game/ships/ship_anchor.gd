class_name ShipAnchor
extends Node3D
## Fait descendre l'ancre de bâbord d'un navire, celle de son modèle, au bout de sa chaîne. Jetée, elle tombe
## d'aplomb le long de la coque, puis l'eau la freine ; levée, elle remonte d'un pas régulier,
## au cabestan. Se pose sur le modèle, dans ses unités.

## Nom de cette ancre dans le modèle : voir `addAnchors` de `ships.js`. Son origine est à l'anneau.
const PART: String = "bower_anchor"
const IRON: Color = Color(0.14, 0.14, 0.16)
## Sous le bossoir, dans les unités du modèle : le fond ne se voit pas.
const DEPTH: float = 8.0
## Chute dans l'air, vitesse que l'eau lui laisse, et vitesse la plus grande du cabestan.
const GRAVITY: float = 4.5
const SINK_SPEED: float = 3.2
const WATER_DRAG: float = 5.0
const WINCH_SPEED: float = 4.0
## Balancement au bout de la chaîne quand elle quitte le bossoir : angle, rythme et durée.
const SWAY: float = 0.07
const SWAY_BEAT: float = 4.0
const SWAY_FADE: float = 0.9
## Maillons : écart entre deux, demi-largeur et épaisseur.
const LINK_GAP: float = 0.21
const LINK_WIDTH: float = 0.085
const LINK_THICKNESS: float = 0.03
## Gerbe quand elle touche l'eau.
const SPLASH_SIZE: float = 0.22

var _anchor: Node3D
var _rest: Transform3D
var _chain := MultiMeshInstance3D.new()
var _bower: Vector3
## De l'anneau au bas des pattes.
var _length: float = 0.0
## Longueur de chaîne sortie, vitesse de la chute, et temps depuis qu'elle a quitté le bossoir.
var _depth: float = 0.0
var _speed: float = 0.0
var _hung: float = 0.0


## `share` : part de la descente déjà faite, pour un navire vu déjà à l'ancre.
static func create(model: Node3D, share: float = 0.0) -> ShipAnchor:
	var made := ShipAnchor.new()
	made._anchor = model.find_child(PART, true, false)
	made._rest = made._anchor.transform
	made._bower = made._rest.origin
	for part: MeshInstance3D in made._anchor.find_children("*", "MeshInstance3D", true, false):
		made._length = maxf(made._length, -part.get_aabb().position.y * made._rest.basis.get_scale().y)
	made._depth = DEPTH * share
	made._hung = INF if share > 0.0 else 0.0
	made._show(Vector3.DOWN)
	return made


func _init() -> void:
	var iron := StandardMaterial3D.new()
	iron.albedo_color = IRON
	iron.roughness = 0.6
	iron.metallic = 0.3
	var link := TorusMesh.new()
	link.outer_radius = LINK_WIDTH
	link.inner_radius = LINK_WIDTH - 2.0 * LINK_THICKNESS
	link.rings = 10
	link.ring_segments = 5
	link.material = iron
	var links := MultiMesh.new()
	links.transform_format = MultiMesh.TRANSFORM_3D
	links.mesh = link
	links.instance_count = ceili(DEPTH / LINK_GAP)
	_chain.multimesh = links
	add_child(_chain)


## `share` : part de la descente chez l'hôte. `down` : la verticale vue du modèle, qui roule
## alors que la chaîne reste d'aplomb.
func advance(share: float, is_falling: bool, elapsed: float, down: Vector3) -> void:
	var before: float = _depth
	if is_falling:
		if _is_wet():
			_speed = lerpf(_speed, SINK_SPEED, 1.0 - exp(-WATER_DRAG * elapsed))
		else:
			_speed += GRAVITY * elapsed
		_depth = minf(_depth + _speed * elapsed, DEPTH)
	else:
		_speed = 0.0
		_depth = move_toward(_depth, DEPTH * share, WINCH_SPEED * elapsed)
	_hung = _hung + elapsed if _depth > 0.0 else 0.0
	var was_dry: bool = _bower.y - before > _length
	if is_falling and was_dry and _is_wet():
		_splash(Vector3(_bower.x, 0.0, _bower.z))
	_show(down)


## Hauteur d'un maillon au-dessus de l'anneau de l'ancre.
static func link_height(index: int) -> float:
	return LINK_GAP * (index + 0.5)


func _is_wet() -> bool:
	return _bower.y - _depth <= _length


func _show(down: Vector3) -> void:
	visible = _depth > 0.02
	if not visible:
		_anchor.transform = _rest
		return
	var sway: float = 0.0
	if is_finite(_hung):
		sway = SWAY * sin(SWAY_BEAT * _hung) * exp(-SWAY_FADE * _hung)
	var way: Vector3 = down.normalized().rotated(Vector3.BACK, sway)
	var front: Vector3 = way.cross(Vector3.RIGHT).cross(way).normalized()
	var side: Vector3 = front.cross(-way)
	var end: Vector3 = _bower + way * _depth
	_anchor.transform = Transform3D(
		Basis(front, -way, side) * Basis.from_scale(_rest.basis.get_scale()), end
	)
	# Les maillons tiennent à l'ancre et sortent un à un du bossoir, tournés d'un quart de tour.
	var links: MultiMesh = _chain.multimesh
	links.visible_instance_count = mini(floori(_depth / LINK_GAP), links.instance_count)
	for index: int in links.visible_instance_count:
		var across: Vector3 = front if index % 2 == 0 else side
		var axis: Vector3 = way.cross(across)
		links.set_instance_transform(index, Transform3D(
			Basis(way * 1.7, axis, across), end - way * link_height(index)
		))


func _splash(place: Vector3) -> void:
	var burst: CPUParticles3D = VolleyEffect.SPLASH_SCENE.instantiate()
	burst.position = place
	burst.scale = Vector3.ONE * SPLASH_SIZE
	add_child(burst)
	burst.finished.connect(burst.queue_free)
	burst.emitting = true
