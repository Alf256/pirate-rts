extends RefCounted
## Un personnage dirigé image par image : il marche, prend une pose, tient un outil, porte.
var body: MeshInstance3D
var walk: Stroller
var place: Vector2
var yaw: float = 0.0
var pose := Vector4.ZERO
var arms := Vector4.ZERO
var low := Vector2.ZERO
var work: float = 0.0
var _scene: MatchScene
func _init(scene: MatchScene, faction: int, index: int, at: Vector2) -> void:
	_scene = scene
	var model: Node3D = FactionModels.create(FactionModels.LABOURERS[faction])
	var all: Array = model.find_children("*", "MeshInstance3D", true, false)
	body = all[index % all.size()]
	body.owner = null; body.get_parent().remove_child(body)
	scene.add_child(body)
	body.scale = Vector3.ONE * ModelScale.TOWNSFOLK
	var old: ShaderMaterial = body.material_override
	var m := ShaderMaterial.new(); m.shader = load("res://assets/essai/people_act.gdshader")
	for p: Dictionary in old.shader.get_shader_uniform_list(): m.set_shader_parameter(p.name, old.get_shader_parameter(p.name))
	body.material_override = m
	walk = Stroller.new(body, 1.0, index * 1.7)
	place = at
	put(&"task", 30); put(&"held", -1); put(&"cargo", -1); put(&"carry", 0.0)
func put(name: StringName, value: Variant) -> void: body.set_instance_shader_parameter(name, value)
func ground(p: Vector2) -> Vector3: return MapSpace.to_scene(p) + Vector3.UP * maxf(_scene._map_display.surface_height(p), 0.0)
## Avance vers ce point à cette allure. Vrai quand il y est.
func toward(to: Vector2, pace: float, dt: float, faces: bool = true) -> bool:
	if faces and place.distance_to(to) > 0.02: yaw = -place.angle_to_point(to)
	place = place.move_toward(to, pace * dt)
	return place.distance_to(to) < 0.02
func face(to: Vector2) -> void: yaw = -place.angle_to_point(to)
## Glisse vers une pose, à cette vitesse.
func ease_to(p: Vector4, q: Vector4, l: Vector2, w: float, dt: float, speed: float = 7.0) -> void:
	var k: float = 1.0 - exp(-speed * dt)
	pose = pose.lerp(p, k); arms = arms.lerp(q, k); low = low.lerp(l, k); work = lerpf(work, w, k)
func show(dt: float) -> void:
	walk.go(ground(place), yaw, dt, true)
	put(&"act_pose", pose); put(&"act_arms", arms); put(&"act_low", low); put(&"work", work)
