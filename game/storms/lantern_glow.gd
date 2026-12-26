class_name LanternGlow
extends MeshInstance3D
## Halo posé sur chaque lanterne d'un modèle. `lantern_glow.gdshader` l'allume dans une
## tempête et l'éteint après.

const MATERIAL_SHADER: Shader = preload("res://game/storms/lantern_glow.gdshader")
## Largeur du halo, en unités de carte.
const WIDTH: float = 1.5
## Ceux d'un navire se voient de loin, sur les deux bords et à la poupe.
const SHIP_WIDTH: float = 2.6

static var _quad: QuadMesh
static var _material: ShaderMaterial


## `model_scale` : échelle à laquelle `model` est affiché.
static func light(model: Node3D, model_scale: float, width: float = WIDTH) -> void:
	for mark: Node3D in model.find_children("lantern_*", "Node3D", true, false):
		halo(mark, width / model_scale)


## Halo de cette largeur, à la place de ce repère.
static func halo(mark: Node3D, width: float) -> LanternGlow:
	var glow := LanternGlow.new()
	glow.mesh = _shared_quad()
	glow.scale = Vector3.ONE * width
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.position = mark.position
	mark.get_parent().add_child(glow)
	return glow


static func _shared_quad() -> QuadMesh:
	if _quad == null:
		_material = ShaderMaterial.new()
		_material.shader = MATERIAL_SHADER
		_quad = QuadMesh.new()
		_quad.material = _material
	return _quad
