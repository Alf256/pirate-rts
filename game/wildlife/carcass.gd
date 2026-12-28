class_name Carcass
extends Node3D
## Baleine prise, amarrée le long d'un baleinier pendant qu'on la dépèce. Elle tourne sur
## elle-même et diminue à mesure qu'on la découpe. Du décor : celui qui la
## montre dit ce qu'il en reste.

const SHADER: Shader = preload("res://game/wildlife/carcass.gdshader")
const CARTOON_SHADER: Shader = preload("res://game/wildlife/cartoon_carcass.gdshader")
const SURFACE_DETAIL: TextureLayered = preload("res://assets/models/surface_detail.webp")
## Demi-largeur d'un baleinier, chaloupes comprises, dans les cotes de son modèle.
const HULL: float = 2.3 * ModelScale.SHIP * ModelScale.SHIP_CLASSES[ShipClass.WHALER]
const GAP: float = 0.12
## Demi-largeur du corps dans le modèle, sans les nageoires.
const GIRTHS: Dictionary[int, float] = {
	WhaleBreed.HUMPBACK: 1.95, WhaleBreed.BLUE: 1.9, WhaleBreed.SPERM: 2.1,
}
## À moitié enfoncée dans l'eau, plus petite que la baleine qui nageait.
const SIZE: float = 0.8
const FLOAT: float = -0.25
## Tours sur elle-même pendant tout le dépeçage.
const TURNS: float = 1.5
## Couchée sur le flanc quand on l'amarre.
const LYING: float = PI / 2.0
const SINK_TIME: float = 2.5
const DEPTH: float = 4.0
const RAIL: float = 1.55
const ROPE: Color = Color(0.33, 0.25, 0.15)

var breed: int = WhaleBreed.HUMPBACK
## Bord où elle est amarrée : 1 à tribord, -1 à bâbord.
var side: float = 1.0

var _body: MeshInstance3D
var _material := ShaderMaterial.new()
var _left: float = 1.0
var _shown: float = 1.0
var _since_done: float = -1.0
var _time: float = 0.0


## À ajouter au nœud d'un navire à l'arrêt, dont l'avant est vers +X.
static func moor(whale_breed: int, is_larboard: bool) -> Carcass:
	var carcass := Carcass.new()
	carcass.breed = whale_breed
	carcass.side = -1.0 if is_larboard else 1.0
	carcass._build()
	carcass._pose()
	return carcass


## Demi-largeur du corps, à la taille du jeu. Il tourne : sa plus grande épaisseur compte.
func girth() -> float:
	var build: Vector3 = WhaleLook.BUILDS[breed]
	return GIRTHS[breed] * maxf(build.y, build.z) * _size()


## Part qui reste à découper, de 1 à 0. À 0, ce qui reste coule.
func show_left(share: float) -> void:
	_left = clampf(share, 0.0, 1.0)


## Les amarres sont coupées, ou tout est à bord : elle coule.
func sink() -> void:
	if _since_done < 0.0:
		_since_done = 0.0


func is_gone() -> bool:
	return _since_done >= SINK_TIME


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	_time += delta
	# Entre deux cargaisons, la découpe avance sans saccade.
	_shown = move_toward(_shown, _left, delta * maxf(0.08, absf(_shown - _left)))
	if _shown <= 0.0:
		sink()
	if _since_done >= 0.0:
		_since_done += delta
	_pose()


func _size() -> float:
	return ModelScale.WHALE * WhaleLook.SIZES[breed] * SIZE


func _build() -> void:
	var source: Node = WhaleLook.model(breed).instantiate()
	var found: MeshInstance3D = source.find_children("*", "MeshInstance3D", true, false)[0]
	_body = MeshInstance3D.new()
	_body.mesh = found.mesh
	if ArtStyle.is_cartoon:
		_material.shader = CARTOON_SHADER
		_material.set_shader_parameter(&"gleam", AnimalGroup.CARTOON_GLEAM)
	else:
		_material.shader = SHADER
		_material.set_shader_parameter(
			&"paint", (found.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture
		)
		_material.set_shader_parameter(&"surface_detail", SURFACE_DETAIL)
	_body.material_override = _material
	source.free()
	position.z = side * (HULL + GAP + girth())
	add_child(_body)
	# La queue vers l'avant du navire, la tête vers l'arrière.
	for x: float in [-6.0, 3.6]:
		add_child(_rope(Vector3(-x * _size(), 0.15, -side * 0.1)))


func _pose() -> void:
	var cut: float = 1.0 - _shown
	_material.set_shader_parameter(&"cut", cut)
	var sunk: float = smoothstep(0.0, SINK_TIME, _since_done)
	var roll: float = side * (LYING + cut * TURNS * TAU) + sin(_time * 0.9) * 0.06
	_body.transform = Transform3D(
		Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, roll) * Basis.from_scale(WhaleLook.BUILDS[breed] * _size()),
		Vector3.UP * (FLOAT + sin(_time * 1.1) * 0.05 - DEPTH * sunk)
	)
	for child: Node in get_children():
		if child != _body:
			(child as Node3D).visible = _since_done < 0.0


func _rope(from: Vector3) -> MeshInstance3D:
	var to := Vector3(from.x * 0.72, RAIL, -side * (GAP + girth() + HULL * 0.35))
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.022
	mesh.bottom_radius = 0.022
	mesh.height = from.distance_to(to)
	mesh.radial_segments = 5
	mesh.rings = 1
	var material := StandardMaterial3D.new()
	material.albedo_color = ROPE
	mesh.material = material
	var rope := MeshInstance3D.new()
	rope.mesh = mesh
	var way: Vector3 = (to - from).normalized()
	var across: Vector3 = way.cross(Vector3.RIGHT).normalized()
	rope.transform = Transform3D(Basis(way.cross(across), way, across), (from + to) / 2.0)
	return rope
