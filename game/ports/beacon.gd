class_name Beacon
extends OmniLight3D
## Feu d'un phare ou d'un quai : ses flammes, son éclat la nuit, le faisceau des phares de
## pierre et, pour celui des naufrageurs, le cercle où il ralentit les navires ennemis. Le
## repère `fire` du modèle donne sa place.

const FLAME_SHADER: Shader = preload("res://game/ports/beacon.gdshader")
## Taille des flammes et du halo, en unités de carte : celles du brasier des naufrageurs.
const FLAMES: Vector2 = Vector2(2.1, 3.0)
const HALO_WIDTH: float = 11.0
const ENERGY: float = 9.0
const REACH: float = 24.0
## Dans la lanterne d'un phare de pierre, puis dans celle du quai : part de cette taille.
const TOWER_SHARE: float = 0.55
const QUAY_SHARE: float = 0.22
## La lanterne du quai n'éclaire que son bout de ponton.
const QUAY_ENERGY: float = 0.4
const RING_COLOR: Color = Color(1.0, 0.62, 0.2, 0.55)

var _model: Node3D
var _flames: MeshInstance3D
var _halo: LanternGlow
## Faisceau d'un phare de pierre, ou null.
var _beam: LightBeam
var _energy: float = ENERGY
var _is_out: bool = false
## Cercle du phare des naufrageurs, ou null.
var _ring: RangeRing
var _flicker: float = randf() * TAU


## Allume le feu de ce modèle, affiché à l'échelle `model_scale`.
static func light(model: Node3D, model_scale: float) -> Beacon:
	return _kindle(model, model_scale, 1.0)


## Feu d'un phare de pierre, et son faisceau qui tourne.
static func light_tower(model: Node3D, model_scale: float) -> Beacon:
	var beacon: Beacon = _kindle(model, model_scale, TOWER_SHARE)
	beacon._beam = LightBeam.create()
	beacon._beam.scale = Vector3.ONE / model_scale
	beacon._beam.position = beacon._flames.position + Vector3.UP * 0.5 / model_scale
	beacon._flames.get_parent().add_child(beacon._beam)
	return beacon


## Petite lanterne au bout d'un quai.
static func light_quay(model: Node3D, model_scale: float) -> Beacon:
	var beacon: Beacon = _kindle(model, model_scale, QUAY_SHARE)
	beacon._energy = ENERGY * QUAY_ENERGY
	return beacon


## `share` : taille du feu, celui des naufrageurs vaut 1.
static func _kindle(model: Node3D, model_scale: float, share: float) -> Beacon:
	var beacon := Beacon.new()
	beacon._model = model
	beacon.light_color = NightLamp.FLAME
	beacon.omni_range = REACH * maxf(share, 0.5)
	beacon.light_specular = 0.2
	beacon.visible = false
	var fire: Node3D = model.find_children("fire_*", "Node3D", true, false)[0]
	var flames := MeshInstance3D.new()
	flames.name = "Flames"
	flames.mesh = _flame_quad()
	flames.scale = Vector3.ONE * share / model_scale
	flames.position = fire.position
	flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fire.get_parent().add_child(flames)
	beacon._flames = flames
	beacon._halo = LanternGlow.halo(fire, HALO_WIDTH * maxf(share, 0.4) / model_scale)
	beacon.position = fire.position + Vector3.UP * FLAMES.y * share / model_scale
	fire.get_parent().add_child(beacon)
	return beacon


## Cercle au ras de l'eau, de rayon `radius`.
func show_range(radius: float) -> void:
	if _ring == null:
		_ring = RangeRing.new()
		# Hors du feu, qui s'éteint le jour.
		_ring.name = "LightRing"
		_ring.top_level = true
		_model.add_child(_ring)
		_ring.global_position = Vector3(_model.global_position.x, 0.5, _model.global_position.z)
	_ring.show_range(radius, RING_COLOR, 0.8)


func show_ring(is_shown: bool) -> void:
	if _ring != null:
		_ring.visible = is_shown


func show_out(is_out: bool) -> void:
	_is_out = is_out
	_flames.visible = not is_out
	_halo.visible = not is_out
	if _beam != null:
		_beam.visible = not is_out


func _process(delta: float) -> void:
	visible = DayLight.lamps > 0.0 and not _is_out
	_flicker += delta
	light_energy = _energy * DayLight.lamps * (
		1.0 + 0.09 * sin(_flicker * 8.0) + 0.06 * sin(_flicker * 19.0)
	)


## Posé sur les braises : son bas est à l'origine.
static func _flame_quad() -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = FLAMES
	quad.center_offset = Vector3.UP * FLAMES.y * 0.5
	var material := ShaderMaterial.new()
	material.shader = FLAME_SHADER
	quad.material = material
	return quad
