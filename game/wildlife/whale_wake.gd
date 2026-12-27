class_name WhaleWake
extends MeshInstance3D
## Sillage très léger d'une baleine en surface. Il suit la courbe de sa route, et s'efface
## quand elle s'enfonce.

const SHADER: Shader = preload("res://game/wildlife/whale_wake.gdshader")
const NOSE: float = 6.0
const LENGTH: float = 24.0
const WIDTH: float = 16.0
const HEIGHT: float = 0.08
## Le corps est en surface au-dessus de la première hauteur, et invisible sous la seconde.
const AFLOAT: float = -0.7
const SUNK: float = -2.2
## Secondes que met l'écume à suivre.
const INERTIA: float = 0.5

var strength: float = 0.0


func _init() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(LENGTH, WIDTH)
	plane.subdivide_width = 14
	plane.center_offset = Vector3(NOSE - LENGTH / 2.0, 0.0, 0.0)
	mesh = plane
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	position.y = HEIGHT
	var material := ShaderMaterial.new()
	material.shader = SHADER
	# Comme les gerbes : sur la mer peinte, mais sous le brouillard.
	material.render_priority = SeaSpray.UNDER_FOG
	material.set_shader_parameter(&"foam_map", SeaSpray.FOAM)
	material_override = material


## `height` : celle du corps. `speed` : de 0, à l'arrêt, à 1.
func follow(height: float, speed: float, curve: float, girth: float, delta: float) -> void:
	var wanted: float = smoothstep(SUNK, AFLOAT, height) * clampf(speed, 0.0, 1.0)
	strength = lerpf(strength, wanted, 1.0 - exp(-delta / INERTIA))
	var material: ShaderMaterial = material_override
	material.set_shader_parameter(&"strength", strength)
	material.set_shader_parameter(&"curve", curve)
	material.set_shader_parameter(&"girth", girth)
	visible = strength > 0.01
