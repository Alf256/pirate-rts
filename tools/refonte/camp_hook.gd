extends RefCounted
## Le camp de trappeurs, puis ses bêtes autour.
const KINDS: Array = [["boar", 0.55, 0.45, 0.45], ["boar", 0.5, 0.45, 0.45], ["boar", 0.36, 0.45, 0.45], ["cow", 0.52, 0.85, 0.8], ["cow", 0.48, 0.85, 0.8], ["goat", 0.55, 0.5, 0.35], ["goat", 0.5, 0.5, 0.35], ["deer", 0.55, 0.75, 0.35], ["agouti", 0.85, 0.12, 0.1], ["agouti", 0.8, 0.12, 0.1], ["iguana", 0.75, 0.1, 0.2], ["iguana", 0.65, 0.1, 0.2], ["flamingo", 0.6, 0.7, 0.2], ["flamingo", 0.55, 0.7, 0.2], ["fowl", 0.8, 0.12, 0.1], ["fowl", 0.8, 0.12, 0.1], ["fowl", 0.75, 0.12, 0.1]]
var spots: Array = [[-1.5, 5.5], [-0.3, 6.2], [0.4, 5.4], [6.5, 1.5], [8.0, 3.0], [-6.5, 2.5], [-7.6, 3.5], [4.0, 5.5], [1.9, 7.2], [2.7, 7.6], [-3.4, 7.0], [-4.2, 7.8], [6.5, 6.5], [7.2, 7.0], [-2.2, 8.4], [-1.5, 8.7], [-1.9, 9.0]]
func apply(_scene: MatchScene) -> void: pass
func variants() -> Array: return [0, 1]
static func beast(kind: Array) -> MeshInstance3D:
	var m: MeshInstance3D = (load("res://assets/essai/b_%s.glb" % kind[0]) as PackedScene).instantiate().find_children("*", "MeshInstance3D", true, false)[0]
	m.owner = null
	m.get_parent().remove_child(m)
	var paint := ShaderMaterial.new()
	paint.shader = load("res://assets/essai/beast.gdshader")
	m.material_override = paint
	m.scale = Vector3.ONE * (kind[1] as float)
	m.set_instance_shader_parameter(&"leg_height", kind[2]); m.set_instance_shader_parameter(&"neck", kind[3])
	return m
func show(scene: MatchScene, n: int) -> void:
	if n == 0: return
	var at: Vector2 = scene._map.all_ports()[15] + Vector2(41.4, 18.1)
	for h: Node in scene.find_children("*", "", true, false):
		if h is Herd: h.visible = false
	var right := Vector2(0.7071, -0.7071); var down := Vector2(0.7071, 0.7071)
	for i: int in KINDS.size():
		var p: Vector2 = at + right * spots[i][0] + down * spots[i][1]
		var b: MeshInstance3D = beast(KINDS[i])
		scene.add_child(b)
		b.global_position = MapSpace.to_scene(p) + Vector3.UP * scene._map_display.surface_height(p)
		b.rotation.y = [0.5, -0.4, 2.6, 0.2, 3.6][i % 5]
		b.set_instance_shader_parameter(&"graze", float(i % 2) * 0.8 if i < 9 else 0.0)
