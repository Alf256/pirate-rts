class_name LightBeam
extends MeshInstance3D
## Faisceau d'un phare : il fait le tour de l'horizon la nuit, tant que le feu brûle.

const SHADER: Shader = preload("res://game/ports/light_beam.gdshader")
## Longueur, puis largeur à la lanterne et au bout, en unités de carte.
const LENGTH: float = 46.0
const NEAR: float = 0.5
const FAR: float = 9.0
## Le faisceau de derrière, plus court.
const BACK: float = 0.55
## Durée d'un tour, en secondes.
const TURN: float = 14.0

static var _fan: ArrayMesh


static func create() -> LightBeam:
	var beam := LightBeam.new()
	beam.name = "Beam"
	beam.mesh = _shared_fan()
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.rotation.y = randf() * TAU
	return beam


func _process(delta: float) -> void:
	rotate_y(-delta * TAU / TURN)


## Deux triangles opposés, coupés en tranches pour que la texture ne se torde pas.
static func _shared_fan() -> ArrayMesh:
	if _fan != null:
		return _fan
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for reach: float in [LENGTH, -LENGTH * BACK]:
		var slices: int = 12
		for slice: int in slices:
			var corners: Array[Vector2] = [
				Vector2(slice, 0), Vector2(slice + 1, 0), Vector2(slice + 1, 1),
				Vector2(slice, 0), Vector2(slice + 1, 1), Vector2(slice, 1),
			]
			for corner: Vector2 in corners:
				var share: float = corner.x / slices
				var width: float = lerpf(NEAR, FAR * absf(reach) / LENGTH, share)
				tool.set_uv(Vector2(share, corner.y))
				tool.add_vertex(Vector3(share * reach, 0.0, (corner.y - 0.5) * width))
	_fan = tool.commit()
	var material := ShaderMaterial.new()
	material.shader = SHADER
	_fan.surface_set_material(0, material)
	return _fan
