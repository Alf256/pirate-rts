class_name Carcass
extends Node3D
## Baleine prise, amarrée le long d'un baleinier pendant qu'on la dépèce. Elle tourne sur
## elle-même et diminue ; une bande de lard monte vers le pont. Du décor : celui qui la
## montre dit ce qu'il en reste.

const SHADER: Shader = preload("res://game/wildlife/carcass.gdshader")
const SURFACE_DETAIL: TextureLayered = preload("res://assets/models/surface_detail.webp")
## Demi-largeur d'un baleinier, chaloupes comprises, dans les cotes de son modèle.
const HULL: float = 2.3 * ModelScale.SHIP * ModelScale.SHIP_CLASSES[ShipClass.WHALER]
const GAP: float = 0.12
## Demi-largeur du corps dans le modèle, sans les nageoires.
const GIRTHS: Dictionary[int, float] = {
	WhaleBreed.HUMPBACK: 1.95, WhaleBreed.BLUE: 1.85, WhaleBreed.SPERM: 2.1,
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
const STRIP: Vector2 = Vector2(0.55, 2.3)
const SKIN: Color = Color(0.24, 0.25, 0.28)
const LARD: Color = Color(0.86, 0.74, 0.56)

var breed: int = WhaleBreed.HUMPBACK
## Bord où elle est amarrée : 1 à tribord, -1 à bâbord.
var side: float = 1.0

var _body: MeshInstance3D
var _strip: MeshInstance3D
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


## Demi-largeur du corps, à la taille du jeu.
func girth() -> float:
	return GIRTHS[breed] * _size()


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
	var source: Node = WhaleLook.MODELS[breed].instantiate()
	var found: MeshInstance3D = source.find_children("*", "MeshInstance3D", true, false)[0]
	_body = MeshInstance3D.new()
	_body.mesh = found.mesh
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
	_strip = MeshInstance3D.new()
	_strip.mesh = _create_strip()
	add_child(_strip)


func _pose() -> void:
	var cut: float = 1.0 - _shown
	_material.set_shader_parameter(&"cut", cut)
	var sunk: float = smoothstep(0.0, SINK_TIME, _since_done)
	var roll: float = side * (LYING + cut * TURNS * TAU) + sin(_time * 0.9) * 0.06
	_body.transform = Transform3D(
		Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, roll) * Basis.from_scale(Vector3.ONE * _size()),
		Vector3.UP * (FLOAT + sin(_time * 1.1) * 0.05 - DEPTH * sunk)
	)
	for child: Node in get_children():
		if child != _body:
			(child as Node3D).visible = _since_done < 0.0
	_strip.visible = _since_done < 0.0 and cut > 0.02
	# Elle part de l'endroit où l'on coupe, et remonte sans cesse vers le palan.
	var pulled: float = fmod(_time * 0.22, 1.0)
	_strip.position = Vector3((cut * 12.9 - 5.5) * _size(), 0.3 + pulled * 0.6, -side * girth() * 0.35)
	_strip.rotation.y = -0.6
	_strip.scale.y = 0.55 + 0.45 * pulled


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


## Bande de lard pendue au palan : la peau d'un côté, la graisse de l'autre.
func _create_strip() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.8
	tool.set_material(material)
	const ROWS: int = 6
	for face: int in 2:
		var out: float = 1.0 if face == 0 else -1.0
		for row: int in ROWS:
			var corners: Array[Vector3] = []
			for point: Vector2i in [
				Vector2i(0, row), Vector2i(1, row), Vector2i(1, row + 1), Vector2i(0, row + 1),
			]:
				var up: float = point.y / float(ROWS)
				# Pincée en haut par le croc, ondulée plus bas.
				var width: float = STRIP.x * (1.0 - 0.75 * up ** 3.0)
				corners.append(Vector3(
					(point.x - 0.5) * width, up * STRIP.y,
					-side * up * 0.6 + sin(up * 5.0) * 0.09 + out * 0.04
				))
			var order: Array[int] = [0, 1, 2, 0, 2, 3]
			if out > 0.0:
				order.reverse()
			for index: int in order:
				tool.set_color(SKIN if out * side > 0.0 else LARD)
				tool.set_normal(Vector3(0.0, 0.2, out).normalized())
				tool.add_vertex(corners[index])
	return tool.commit()
