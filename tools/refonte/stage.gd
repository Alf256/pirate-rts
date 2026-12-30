extends RefCounted
## Outils communs des petits films : caméra, bêtes, fumée, repère de l'écran.
const Actor = preload("/home/user/scratch/actor.gd")
var scene: MatchScene; var cam: MatchCamera; var origin: Vector2
const RIGHT := Vector2(0.7071, -0.7071)
const DOWN := Vector2(0.7071, 0.7071)
func at(r: float, d: float) -> Vector2: return origin + RIGHT * r + DOWN * d
func up(p: Vector2) -> Vector3: return MapSpace.to_scene(p) + Vector3.UP * maxf(scene._map_display.surface_height(p), 0.0)
func look(p: Vector2, size: float) -> void:
	var f: Vector3 = -cam.global_basis.z
	cam.look_at_map(p + Vector2(f.x, f.z) * up(p).y / -f.y); cam.size = size; cam._wanted_size = size
func mesh(path: String) -> MeshInstance3D:
	var m: MeshInstance3D = (load(path) as PackedScene).instantiate().find_children("*", "MeshInstance3D", true, false)[0]
	m.owner = null; m.get_parent().remove_child(m); return m
func puff(name: String, place: Vector3, size: float, color: Variant = null, amount: int = 0) -> void:
	var b: CPUParticles3D = (load("res://game/combat/%s.tscn" % name) as PackedScene).instantiate()
	b.scale = Vector3.ONE * size
	if color != null: b.color = color
	if amount > 0: b.amount = amount
	scene.add_child(b); b.global_position = place; b.emitting = true
func paint(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = color; m.roughness = 0.95; return m
func rod(radius: float, length: float, color: Color) -> MeshInstance3D:
	var c := CylinderMesh.new(); c.top_radius = radius; c.bottom_radius = radius; c.height = length; c.radial_segments = 10
	var m := MeshInstance3D.new(); m.mesh = c; m.material_override = paint(color); scene.add_child(m); return m
## Une bête sculptée, avec son pas.
class Beast:
	extends RefCounted
	var body: MeshInstance3D; var place: Vector2; var yaw: float = 0.0; var size: float
	var stride: float = 0.0; var pace: float = 0.0; var graze: float = 0.0; var dead: float = 0.0; var girth: float
	func to(p: Vector2, speed: float, dt: float) -> void:
		var d: float = place.distance_to(p)
		var wanted: float = 0.0
		if d > 0.03:
			yaw = lerp_angle(yaw, -place.angle_to_point(p), 1.0 - exp(-9.0 * dt)); place = place.move_toward(p, speed * dt); wanted = clampf(speed / 1.2, 0.5, 1.6)
			stride += speed * dt / size * 4.2
		pace = lerpf(pace, wanted, 1.0 - exp(-10.0 * dt))
	func show(stage: Object, dt: float) -> void:
		var hop: float = sin(minf(dead, 1.0) * PI) * 0.12
		var fall: float = ease(minf(dead, 1.0), 2.0)
		var ground: Vector3 = stage.up(place)
		body.global_transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, fall * PI * 0.47) * Basis.from_scale(Vector3.ONE * size), ground + Vector3.UP * (hop + fall * girth * size))
		body.set_instance_shader_parameter(&"pace", pace * (1.0 - fall)); body.set_instance_shader_parameter(&"stride", stride); body.set_instance_shader_parameter(&"graze", graze * (1.0 - fall))
func beast(kind: String, size: float, leg: float, neck: float, girth: float, p: Vector2, yaw: float) -> Beast:
	var b := Beast.new(); b.body = mesh("res://assets/essai/b_%s.glb" % kind); b.size = size; b.girth = girth; b.place = p; b.yaw = yaw
	var m := ShaderMaterial.new(); m.shader = load("res://assets/essai/beast.gdshader"); b.body.material_override = m; scene.add_child(b.body)
	b.body.set_instance_shader_parameter(&"leg_height", leg); b.body.set_instance_shader_parameter(&"neck", neck)
	return b
