class_name WhaleBlow
extends MultiMeshInstance3D
## Souffle d'une baleine : une bouffée de vapeur qui jaillit de l'évent, s'évase, puis se
## dissipe là où elle est née pendant que la baleine avance.

const SHADER: Shader = preload("res://game/wildlife/whale_blow.gdshader")
const PUFFS: int = 110
## Durée du jet, en secondes, et freinage de la vapeur dans l'air, par seconde.
const JET: float = 0.7
const DRAG: float = 3.2
const LIFE_MIN: float = 1.3
const LIFE_MAX: float = 2.7
## La vapeur retombe à peine : part de la hauteur, par seconde au carré.
const FALL: float = 0.035
## Tout le souffle tient dans ce rayon autour de l'évent.
const REACH: float = 40.0


class Puff:
	extends RefCounted
	var birth: Vector3
	## Chemin qu'elle fera avant de s'arrêter.
	var push: Vector3
	var age: float = 0.0
	var life: float
	var size: float
	var fall: float
	var draw: float = randf()

	func place() -> Vector3:
		return birth + push * (1.0 - exp(-DRAG * age)) + Vector3.DOWN * fall * age * age

	func width() -> float:
		return size * lerpf(0.2, 1.0, 1.0 - exp(-1.7 * age))


var puffs: Array[Puff] = []

var _jet_left: float = 0.0
## Bouffées à lâcher, avec la part de la prochaine.
var _due: float = 0.0
var _width: float
var _height: float
var _lean: Vector2


func _init() -> void:
	top_level = true
	var material := ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter(&"foam_map", SeaSpray.FOAM)
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	# Deux souffles peuvent se suivre avant que le premier soit dissipé.
	multimesh.instance_count = PUFFS * 2
	multimesh.visible_instance_count = 0
	show_over_fog(false)


## Le souffle d'une baleine lointaine se voit par-dessus le brouillard.
func show_over_fog(is_over: bool) -> void:
	material_override.render_priority = SeaSpray.OVER_FOG if is_over else SeaSpray.UNDER_FOG
	(material_override as ShaderMaterial).set_shader_parameter(
		&"color", SeaSpray.INK if is_over else SeaSpray.WHITE
	)


## `shape` : largeur et hauteur. `lean` : penchant vers l'avant et la droite, par unité de hauteur.
func breathe(shape: Vector2, lean: Vector2) -> void:
	_jet_left = JET
	_due = 0.0
	_width = shape.x
	_height = shape.y
	_lean = lean


func is_blowing() -> bool:
	return _jet_left > 0.0


## `vent` : place de l'évent en ce moment. Sous l'eau, le jet se coupe net.
func advance(delta: float, vent: Vector3, yaw: float, is_open: bool) -> void:
	for puff: Puff in puffs:
		puff.age += delta
	puffs = puffs.filter(func(puff: Puff) -> bool: return puff.age < puff.life)
	if not is_open:
		_jet_left = 0.0
	if _jet_left > 0.0:
		var spent: float = minf(delta, _jet_left)
		_due += PUFFS * spent / JET
		while _due >= 1.0 and puffs.size() < multimesh.instance_count:
			_due -= 1.0
			_release(vent, yaw, randf() * spent)
		_jet_left -= spent
		custom_aabb = AABB(vent - Vector3.ONE * REACH, Vector3.ONE * REACH * 2.0)
	_draw()


## Le jet part fort puis faiblit : la colonne se remplit de haut en bas.
func _release(vent: Vector3, yaw: float, age: float) -> void:
	var puff := Puff.new()
	puff.age = age
	var force: float = lerpf(0.3, 1.0, _jet_left / JET) * randf_range(0.62, 1.08)
	var spread: Vector2 = Vector2.from_angle(randf() * TAU) * sqrt(randf()) * _width * 0.5
	var side: Vector3 = Vector3(
		_lean.x * _height + spread.x, 0.0, _lean.y * _height + spread.y
	).rotated(Vector3.UP, yaw)
	puff.birth = vent
	puff.push = (Vector3.UP * _height + side) * force
	puff.life = randf_range(LIFE_MIN, LIFE_MAX)
	puff.size = _width * lerpf(0.6, 1.0, force) * randf_range(0.7, 1.15)
	puff.fall = _height * FALL
	puffs.append(puff)


func _draw() -> void:
	multimesh.visible_instance_count = puffs.size()
	for index: int in puffs.size():
		var puff: Puff = puffs[index]
		multimesh.set_instance_transform(
			index, Transform3D(Basis.from_scale(Vector3.ONE * puff.width()), puff.place())
		)
		multimesh.set_instance_custom_data(index, Color(puff.age / puff.life, puff.draw, 0.0))
