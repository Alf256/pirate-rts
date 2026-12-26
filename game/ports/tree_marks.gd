class_name TreeMarks
extends MultiMeshInstance3D
## Cercles aux pieds des arbres qu'une scierie coupera, vus à travers le feuillage.

const RADIUS: float = 1.1
const WIDTH: float = 0.22
const COLOR: Color = Color(1.0, 0.86, 0.45, 0.85)
const HEIGHT: float = 0.15


func _init() -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = RADIUS - WIDTH
	ring.outer_radius = RADIUS
	ring.rings = 24
	ring.ring_segments = 4
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = COLOR
	material.no_depth_test = true
	material.render_priority = 9
	ring.material = material
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = ring
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Il suit les arbres, pas le bâtiment.
	top_level = true


func show_trees(forest: Forest, trees: PackedInt32Array) -> void:
	multimesh.instance_count = trees.size()
	for index: int in trees.size():
		multimesh.set_instance_transform(index, Transform3D(
			Basis.IDENTITY, forest.place_of(trees[index]).origin + Vector3.UP * HEIGHT
		))
