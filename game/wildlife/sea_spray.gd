class_name SeaSpray
extends MultiMeshInstance3D
## Gerbes d'eau et ronds d'écume là où un animal perce la surface.

const SHADER: Shader = preload("res://game/wildlife/sea_spray.gdshader")
const FOAM: Texture2D = preload("res://assets/world/foam.webp")
const UNDER_FOG: int = -105
const OVER_FOG: int = -95
const WHITE: Color = Color(1.0, 0.98, 0.93)
## Le blanc ne se verrait pas sur la carte de parchemin.
const INK: Color = Color(0.1, 0.36, 0.5)


class Burst:
	extends RefCounted
	var place: Vector2
	## De 0, au début, à 1.
	var age: float
	## Rayon du rond d'écume et hauteur de la gerbe.
	var radius: float
	var height: float
	## Penchant de la gerbe, vers l'avant et sur le côté, par unité de hauteur.
	var lean: Vector2

	static func create(
		where: Vector2, how_old: float, width: float, top: float, slant: Vector2 = Vector2.ZERO
	) -> Burst:
		var burst := Burst.new()
		burst.place = where
		burst.age = how_old
		burst.radius = width
		burst.height = top
		burst.lean = slant
		return burst


func _init(most: int) -> void:
	var material := ShaderMaterial.new()
	material.shader = SHADER
	# Sur la mer peinte, mais sous le brouillard.
	material.render_priority = UNDER_FOG
	material.set_shader_parameter(&"foam_map", FOAM)
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = _create_mesh()
	multimesh.instance_count = most
	multimesh.visible_instance_count = 0


## Le souffle d'une baleine lointaine se voit par-dessus le brouillard.
func show_over_fog(is_over: bool) -> void:
	material_override.render_priority = OVER_FOG if is_over else UNDER_FOG
	(material_override as ShaderMaterial).set_shader_parameter(&"color", INK if is_over else WHITE)


func show_bursts(bursts: Array[Burst]) -> void:
	multimesh.visible_instance_count = mini(bursts.size(), multimesh.instance_count)
	for index: int in multimesh.visible_instance_count:
		var burst: Burst = bursts[index]
		multimesh.set_instance_transform(
			index, Transform3D(
				Basis(Vector3.RIGHT, Vector3(burst.lean.x, 1.0, burst.lean.y), Vector3.BACK),
				MapSpace.to_scene(burst.place)
			)
		)
		multimesh.set_instance_custom_data(
			index, Color(burst.age, burst.radius, burst.height, burst.place.x * 0.37)
		)


## Un carré couché pour le rond d'écume, puis un carré debout pour la gerbe. Le
## shader leur donne leur taille et tourne le second vers la caméra.
static func _create_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for is_upright: bool in [false, true]:
		for corner: Vector2 in [
			Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1),
		]:
			tool.set_uv(corner)
			tool.set_uv2(Vector2(float(is_upright), 0.0))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3(corner.x * 2.0 - 1.0, 0.0, corner.y * 2.0 - 1.0))
	return tool.commit()
