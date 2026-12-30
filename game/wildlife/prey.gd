class_name Prey
extends Node3D
## La bête que les trappeurs viennent de tirer : elle tombe sur le flanc, on la dépèce, puis un
## homme l'emporte sur son dos, sans sa peau.

const SHADER: Shader = preload("res://game/wildlife/prey.gdshader")
## Le cerf, sur lequel le shader est réglé : sa place et ses mesures, bois compris, puis la hauteur
## de son dos et le début de la tête des autres bêtes.
const DEER_START: float = -1.203
const DEER_SIZE := Vector3(3.01, 2.35, 1.07)
const HEAD: float = 1.05
## Hauteur du flanc d'un cerf, et celle des autres en part de leur taille.
const DEER_FLANK: float = 1.45
const FLANK: float = 0.6
## Longueur d'un cerf dans le jeu.
const DEER_LENGTH: float = DEER_SIZE.x * ModelScale.DEER
const FALL_TIME: float = 0.65
## Il est un peu plus petit sur le dos d'un homme, courbé.
const WORN_SCALE: float = 0.87
## Sa place sur la nuque, dans le repère de la figure, en unités de carte.
const NAPE := Vector3(-0.09, 0.62, 0.0)

## Où il est tombé, sur le sol, tourné comme de son vivant.
var ground: Transform3D
## Sa taille par rapport à celle d'un cerf.
var size: float

var _body: MeshInstance3D
var _scale: float
var _girth: float
var _flank: float
var _fall: float = 0.0
var _is_lifted: bool = false
var _lifted_from: Transform3D


## `place` : sa place dans la scène, taille comprise. `is_deer` : ses bois dépassent de son dos.
static func create(model: Mesh, place: Transform3D, is_deer: bool) -> Prey:
	var prey := Prey.new()
	prey.top_level = true
	prey._scale = place.basis.get_scale().x
	prey.ground = place.orthonormalized()
	var box: AABB = model.get_aabb()
	prey.size = box.size.x * prey._scale / DEER_LENGTH
	prey._girth = box.size.z * 0.4 * prey._scale
	prey._flank = DEER_FLANK if is_deer else box.size.y * FLANK
	var paint := ShaderMaterial.new()
	paint.shader = SHADER
	var own: BaseMaterial3D = model.surface_get_material(0)
	paint.set_shader_parameter(&"is_tinted", own.albedo_texture == null)
	paint.set_shader_parameter(&"skin", own.albedo_texture)
	if not is_deer:
		var fit: Vector3 = DEER_SIZE / box.size
		paint.set_shader_parameter(&"fit_scale", fit)
		paint.set_shader_parameter(&"fit_shift", Vector3(DEER_START - box.position.x * fit.x, 0.0, 0.0))
		paint.set_shader_parameter(&"head", HEAD)
	prey._body = MeshInstance3D.new()
	prey._body.mesh = model
	prey._body.material_override = paint
	prey.add_child(prey._body)
	prey._lay()
	return prey


func is_down() -> bool:
	return _fall >= 1.0


## Vers l'avant de la bête, puis vers son dos, une fois couchée.
func forward() -> Vector2:
	return MapSpace.to_map(ground.basis.x)


func back() -> Vector2:
	return MapSpace.to_map(ground.basis.z)


func place() -> Vector2:
	return MapSpace.to_map(ground.origin)


## `share` : la part dépecée, de 0 à 1.
func flay(share: float) -> void:
	_body.set_instance_shader_parameter(&"flay", share)


## Elle passe sur la nuque de cette figure, les pattes ramenées devant. `share` : de l'herbe, 0,
## à son dos, 1.
func wear(figure: MeshInstance3D, stride: float, share: float) -> void:
	if not _is_lifted:
		_is_lifted = true
		_lifted_from = _body.global_transform
	var man: Transform3D = figure.global_transform.orthonormalized()
	var draped: Basis = (
		Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.45)
		* Basis.from_scale(Vector3.ONE * _scale * WORN_SCALE)
	)
	var nape: Vector3 = NAPE + Vector3.UP * absf(sin(stride)) * 0.02
	var worn := Transform3D(man.basis * draped, man * (nape - draped * (Vector3.UP * _flank)))
	if share < 1.0:
		worn = _lifted_from.interpolate_with(worn, share)
		worn.origin += Vector3.UP * sin(share * PI) * 0.15
	_body.global_transform = worn
	_body.set_instance_shader_parameter(&"slack", share)


func _process(delta: float) -> void:
	if is_down() or _is_lifted:
		return
	_fall = minf(_fall + delta / FALL_TIME, 1.0)
	_lay()


## Elle sursaute, puis se couche sur le flanc.
func _lay() -> void:
	var share: float = _fall * _fall
	_body.transform = Transform3D(
		ground.basis * Basis(Vector3.RIGHT, share * PI * 0.47) * Basis.from_scale(Vector3.ONE * _scale),
		ground.origin + Vector3.UP * (sin(_fall * PI) * 0.12 + share * _girth)
	)
