extends RefCounted
## Le blé doré : il pousse, dore, puis les paysans le moissonnent.
const Actor = preload("/home/user/scratch/actor.gd")
const HARVEST: float = 12.0   # début de la moisson, en secondes
const PACE: float = 0.8
var _scene: MatchScene; var _cam: MatchCamera; var _field: MeshInstance3D; var _mat: ShaderMaterial
var _mowers: Array = []; var _binders: Array = []; var _bearer: Actor
var _sheaves: Array = []; var _spots: Array = []; var _load: MeshInstance3D
var _center: Vector2; var _step: Array = [0, 1]
var _bear: int = 0; var _bear_time: float = 0.0
func apply(_s: MatchScene) -> void: pass
func at(x: float, z: float) -> Vector2: return MapSpace.to_map(_field.global_transform * Vector3(x, 0, z))
func _mesh(path: String) -> MeshInstance3D:
	var m: MeshInstance3D = (load(path) as PackedScene).instantiate().find_children("*", "MeshInstance3D", true, false)[0]
	m.owner = null; m.get_parent().remove_child(m); return m
func begin(scene: MatchScene, cam: MatchCamera) -> void:
	_scene = scene; _cam = cam
	for d: Node in scene.find_children("*", "", true, false):
		if d is DepositNode and d._goods == Goods.FOOD and d._state == DepositNode.OPENED and d._wheat != null:
			var old: MeshInstance3D = d._wheat._plants
			old.visible = false; d._wheat.set_process(false)
			for c: FieldCrew in d._wheat.crews(): c.visible = false; c._workers.visible = false; c.set_process(false); c._workers.set_process(false)
			_field = _mesh("res://assets/essai/wfilm.glb"); old.get_parent().add_child(_field); _field.transform = old.transform
			_mat = ShaderMaterial.new(); _mat.shader = load("res://assets/essai/wheat_film.gdshader"); _field.material_override = _mat
			var corn: MeshInstance3D = d._plants
			corn.visible = false
			var c2: MeshInstance3D = _mesh("res://assets/essai/f1.glb"); corn.get_parent().add_child(c2); c2.transform = corn.transform
			var m2 := ShaderMaterial.new(); m2.shader = load("res://assets/essai/field_plants.gdshader"); c2.material_override = m2
			c2.set_instance_shader_parameter(&"reaped", 0.12); d.set_process(false)
	_center = at(0, -0.5)
	_mat.set_shader_parameter(&"mow_way", at(-5.2, 0).direction_to(at(5.2, 0)))
	var F: int = Faction.FRENCH
	for i: int in 4: _mowers.append(Actor.new(scene, F, [0, 1, 0, 1][i], at(-5.9, lane(i))))
	for i: int in 2: _binders.append(Actor.new(scene, F, 2 if i == 0 else 3, at(-5.85, -2.3 + i * 0.6)))
	_bearer = Actor.new(scene, F, 0, at(-5.85, -1.0))
	for i: int in 9: _spots.append(Vector2(-4.7 + i * 1.15, -3.9 + (0.35 if i % 2 else -0.35)))
	for s: Vector2 in _spots:
		var m: MeshInstance3D = _mesh("res://assets/essai/sheaf.glb")
		var p := StandardMaterial3D.new(); p.vertex_color_use_as_albedo = true; p.roughness = 0.9; p.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.material_override = p; _field.add_child(m); m.position = Vector3(s.x, 0, s.y); m.scale = Vector3.ONE * 0.001; _sheaves.append(m)
	_load = _mesh("res://assets/essai/sheaf.glb"); _load.material_override = (_sheaves[0] as MeshInstance3D).material_override; scene.add_child(_load); _load.visible = false
## Vise un point au sol, à la bonne hauteur.
func look(p: Vector2) -> void:
	var f: Vector3 = -_cam.global_basis.z
	var h: float = maxf(_scene._map_display.surface_height(p), 0.0)
	_cam.look_at_map(p + Vector2(f.x, f.z) * h / -f.y)
func lane(i: int) -> float: return -3.91 + ((i + 0.5) / 4.0 - 0.5) * 2.24
func step(t: float, dt: float) -> void:
	var is_near: bool = t >= HARVEST - 1.0
	_mat.set_shader_parameter(&"clock", t)
	_mat.set_shader_parameter(&"growth", smoothstep(-3.0, 5.5, t))
	_mat.set_shader_parameter(&"ripeness", smoothstep(4.5, 10.0, t))
	var h: float = maxf(t - HARVEST, 0.0)
	_mat.set_shader_parameter(&"mown", h * PACE - 0.25 if h > 0.0 else -1.0)
	for i: int in 4:
		var a: Actor = _mowers[i]
		var x: float = maxf(-6.0 - i * 0.7 + h * PACE, -5.9)
		# La faux part vite vers la gauche et revient lentement ; il avance au retour.
		var beat: float = fposmod(maxf(h - i * 0.6, 0.0) * 0.8 + i * 0.23, 1.0)
		var cut: float = smoothstep(0.0, 0.34, beat) - smoothstep(0.42, 1.0, beat)
		x += (smoothstep(0.42, 1.0, beat) - beat) * PACE * 0.5
		a.place = at(x, lane(i)); a.yaw = -at(0, 0).angle_to_point(at(1, 0)); a.put(&"held", 2)
		a.ease_to(Vector4(0.7, 0.95, -0.34 - 0.1 * sin(beat * PI), lerpf(-0.95, 0.95, cut)), Vector4(0.3, 0.6, 0.1, 0.1), Vector2.ZERO, 1.0, dt, 16.0)
		a.show(dt)
	for i: int in 2: _bind(_binders[i], i, h, dt)
	_carry(h, dt)
	var people: Array = _mowers + _binders + [_bearer]
	var spots := PackedVector4Array()
	for a: Actor in people: spots.append(Vector4(a.place.x, a.place.y, 0.42, 0))
	spots.append(Vector4(0, 0, 0, 0))
	_mat.set_shader_parameter(&"walkers", spots)
	if is_near:
		var focus: Vector2 = at(-4.3 + h * 0.36, -2.7)
		look(focus); _cam.size = 6.2
	else:
		look(_center); _cam.size = lerpf(9.6, 7.8, smoothstep(0.0, HARVEST, t))
	_cam._wanted_size = _cam.size
## Une glaneuse ramasse, noue, dresse la gerbe, puis passe à la suivante.
var _bound: Array = [0.0, 0.0]
func _bind(a: Actor, i: int, h: float, dt: float) -> void:
	var n: int = _step[i]
	if n >= _spots.size(): a.show(dt); return
	var spot: Vector2 = _spots[n]
	var to: Vector2 = at(spot.x - 0.42, spot.y + 0.1)
	var is_cut: bool = h * PACE - 6.4 > spot.x + 0.2 - 1.6
	if not a.toward(to if is_cut else at(clampf(spot.x - 0.9, -5.85, maxf(-5.85, -7.6 + h * PACE)), spot.y + 0.4), 1.5, dt) or not is_cut:
		_bound[i] = 0.0
		a.ease_to(Vector4.ZERO, Vector4.ZERO, Vector2.ZERO, 0.0, dt, 8.0)
	else:
		_bound[i] += dt
		var k: float = _bound[i]
		a.face(at(spot.x, spot.y))
		var tie: float = sin(k * 13.0) * 0.16
		if k < 1.5: a.ease_to(Vector4(0.95 + tie, 0.95 - tie, -0.85, tie), Vector4(0.45, 0.45, 0.25, 0.25), Vector2(0, 0.9), 1.0, dt, 8.0)
		else: a.ease_to(Vector4(1.15, 1.15, -0.2, 0), Vector4(0.4, 0.4, 0.2, 0.2), Vector2.ZERO, 1.0, dt, 7.0)
		var g: float = smoothstep(0.35, 1.7, k)
		var m: MeshInstance3D = _sheaves[n]
		m.scale = Vector3.ONE * maxf(g * 1.25, 0.001) ; m.rotation.x = (1.0 - g) * 1.2
		if k > 2.0: _step[i] += 2; _bound[i] = 0.0
	a.show(dt)
## Il prend la première gerbe, la jette sur son dos et la rapporte à la ferme.
func _carry(h: float, dt: float) -> void:
	var a: Actor = _bearer
	var spot: Vector2 = _spots[0]
	_bear_time += dt
	if _bear == 0:
		if h > 4.2 and a.toward(at(spot.x - 0.38, spot.y + 0.05), 1.5, dt): _bear = 1; _bear_time = 0.0
		a.ease_to(Vector4.ZERO, Vector4.ZERO, Vector2.ZERO, 0.0, dt)
	elif _bear == 1:
		a.face(at(spot.x, spot.y))
		if _bear_time < 0.7: a.ease_to(Vector4(0.9, 0.9, -0.9, 0), Vector4(0.4, 0.4, 0.2, 0.2), Vector2(0, 1), 1.0, dt, 9.0)
		else:
			(_sheaves[0] as MeshInstance3D).visible = false; _load.visible = true
			a.ease_to(Vector4(2.35, 2.2, -0.16, 0), Vector4(0.35, 0.4, 1.35, 1.3), Vector2.ZERO, 1.0, dt, 6.0)
		if _bear_time > 1.6: _bear = 2
	else:
		a.toward(at(-5.85, -2.6) if _bear == 2 else at(-5.85, 4.7), 1.05, dt)
		if _bear == 2 and a.place.distance_to(at(-5.85, -2.6)) < 0.05: _bear = 3
		a.ease_to(Vector4(2.35, 2.2, -0.16, 0), Vector4(0.35, 0.4, 1.35, 1.3), Vector2.ZERO, 1.0, dt, 6.0)
	a.show(dt)
	if _load.visible:
		# De ses mains au sol à son dos.
		var up: float = smoothstep(0.7, 1.35, _bear_time) if _bear == 1 else 1.0
		var body: Transform3D = a.body.global_transform.orthonormalized()
		var bob: float = absf(sin(a.walk.gait.stride)) * 0.02
		var from := Vector3(0.36, 0.1, 0); var to := Vector3(-0.17, 0.5 + bob, 0)
		var mid: Vector3 = from.lerp(to, up) + Vector3.UP * sin(up * PI) * 0.45
		_load.global_transform = Transform3D(body.basis * Basis(Vector3(0, 0, 1), lerpf(0.0, 0.5 + PI * 0.5, up)) * Basis.from_scale(Vector3.ONE * 0.85), body * (mid + Vector3(0.22 * up, -0.02, 0)))
