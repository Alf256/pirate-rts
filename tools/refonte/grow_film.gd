extends RefCounted
const Actor = preload("/home/user/scratch/actor.gd")
const HARVEST: float = 31.0   # début de la moisson, en secondes
const PACE: float = 0.3
var _scene: MatchScene; var _cam: MatchCamera; var _field: MeshInstance3D; var _mat: ShaderMaterial; var _corn: ShaderMaterial
var _mowers: Array = []; var _binders: Array = []; var _bearer: Actor
var _sheaves: Array = []; var _spots: Array = []; var _load: MeshInstance3D
var _ground_plan: Transform3D; var _chores: Array = []; var _logs: Array = []; var _seeds: CPUParticles3D
var _center: Vector2; var _step: Array = [0, 1]
var _bear: int = 0; var _bear_time: float = 0.0
func apply(_s: MatchScene) -> void: pass
func at(x: float, z: float) -> Vector2: return MapSpace.to_map(_field.global_transform * Vector3(x, 0, z))
func base(x: float, z: float) -> Vector2: return MapSpace.to_map(_ground_plan * Vector3(x, 0, z))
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
			_field = _mesh("res://assets/essai/wfilm.glb"); old.get_parent().add_child(_field); _field.transform = old.transform; _ground_plan = _field.global_transform; _field.transform = old.transform * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -1))
			_mat = ShaderMaterial.new(); _mat.shader = load("res://assets/essai/wheat_film.gdshader"); _field.material_override = _mat
			var corn: MeshInstance3D = d._plants
			corn.visible = false
			var c2: MeshInstance3D = _mesh("res://assets/essai/cgrow.glb"); corn.get_parent().add_child(c2); c2.transform = corn.transform
			var m2 := ShaderMaterial.new(); m2.shader = load("res://assets/essai/corn_grow.gdshader"); c2.material_override = m2
			_corn = m2; d.set_process(false)
	for c: Node in scene.find_children("*", "", true, false):
		if c is FieldCrew: c.visible = false; c.set_process(false)
		if c is FieldCrew and c._workers != null: c._workers.visible = false; c._workers.set_process(false)
	_weed(scene)
	_center = base(5.3, 4.9)
	_mat.set_shader_parameter(&"mow_way", at(-5.2, 0).direction_to(at(5.2, 0)))
	var F: int = Faction.FRENCH
	for i: int in 4: _mowers.append(Actor.new(scene, F, [0, 1, 0, 1][i], at(-5.9, lane(i))))
	for i: int in 2: _binders.append(Actor.new(scene, F, 2 if i == 0 else 3, at(-5.85, -2.3 + i * 0.6)))
	_bearer = Actor.new(scene, F, 0, at(-5.85, -1.0))
	for i: int in 5: _spots.append(Vector2(-4.9 + i * 1.1, -4.39 + (0.2 if i % 2 else -0.2)))
	for s: Vector2 in _spots:
		var m: MeshInstance3D = _mesh("res://assets/essai/sheaf.glb")
		var p := StandardMaterial3D.new(); p.vertex_color_use_as_albedo = true; p.roughness = 0.9; p.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.material_override = p; _field.add_child(m); m.position = Vector3(s.x, 0, s.y); m.scale = Vector3.ONE * 0.001; _sheaves.append(m)
	_plan()
	_load = _mesh("res://assets/essai/sheaf.glb"); _load.material_override = (_sheaves[0] as MeshInstance3D).material_override; scene.add_child(_load); _load.visible = false
func look(p: Vector2) -> void:
	var f: Vector3 = -_cam.global_basis.z
	var h: float = maxf(_scene._map_display.surface_height(p), 0.0)
	_cam.look_at_map(p + Vector2(f.x, f.z) * h / -f.y)
func lane(_i: int) -> float: return -4.39
func step(t: float, dt: float) -> void:
	_mat.set_shader_parameter(&"clock", t)
	_mat.set_shader_parameter(&"growth", clampf((t + 0.5) / 15.0, 0.0, 1.0))
	_mat.set_shader_parameter(&"ripeness", clampf((t - 9.0) / 21.0, 0.0, 1.0))
	_corn.set_shader_parameter(&"clock", t); _corn.set_shader_parameter(&"growth", clampf((t + 0.5) / 28.0, 0.0, 1.0))
	var h: float = maxf(t - HARVEST, 0.0)
	_mat.set_shader_parameter(&"mown", h * PACE - 0.25 if h > 0.0 else -1.0)
	for i: int in 4:
		var a: Actor = _mowers[i]
		if _busy(i, t, dt): continue
		var x: float = maxf(-6.0 + h * PACE, -5.9)
		# La faux part vite vers la gauche et revient lentement ; il avance au retour.
		var beat: float = fposmod(h * 0.66, 1.0)
		var cut: float = smoothstep(0.0, 0.34, beat) - smoothstep(0.42, 1.0, beat)
		x += (smoothstep(0.42, 1.0, beat) - beat) * PACE * 0.5
		a.place = at(x, lane(i)); a.yaw = -at(0, 0).angle_to_point(at(1, 0)); a.put(&"held", 2)
		a.ease_to(Vector4(0.7, 0.95, -0.34 - 0.1 * sin(beat * PI), lerpf(-0.95, 0.95, cut)), Vector4(0.3, 0.6, 0.1, 0.1), Vector2.ZERO, 1.0, dt, 16.0)
		a.show(dt)
	for i: int in 2:
		if not _busy(4 + i, t, dt):
			if _step[0] >= 3 or _bear > 0: _carry(h, dt)
			else: _bind(_binders[i], i, h, dt)
	_busy(6, t, dt)
	var people: Array = _mowers + _binders + [_bearer]
	var spots := PackedVector4Array()
	for a: Actor in people: spots.append(Vector4(a.place.x, a.place.y, 0.42, 0))
	spots.append(Vector4(0, 0, 0, 0))
	_mat.set_shader_parameter(&"walkers", spots)
	var k: float = smoothstep(HARVEST - 4.0, HARVEST + 3.0, t)
	look(_center.lerp(base(5.0 - h * 0.12, 4.0), k)); _cam.size = lerpf(8.6, 6.0, k)
	_cam._wanted_size = _cam.size
var _bound: Array = [0.0, 0.0]
func _bind(a: Actor, i: int, h: float, dt: float) -> void:
	var n: int = _step[i]
	if n >= _spots.size(): a.show(dt); return
	var spot: Vector2 = _spots[n]
	var to: Vector2 = at(spot.x - 0.42, spot.y + 0.1)
	var is_cut: bool = h * PACE - 6.0 > spot.x + 0.45
	if not a.toward(to if is_cut else at(clampf(spot.x - 0.9, -5.85, maxf(-5.85, -7.3 + h * PACE)), spot.y + 0.4), 1.5, dt) or not is_cut:
		_bound[i] = 0.0
		# Elle râtelle les épis coupés en attendant d'en avoir une gerbe.
		a.face(at(0.0, spot.y + 0.1)); var rake: float = sin(h * 2.6)
		a.ease_to(Vector4(0.85 + 0.25 * rake, 0.85 - 0.2 * rake, -0.7, 0.2 * rake), Vector4(0.35, 0.35, 0.25, 0.25), Vector2(0, 0.7), 1.0, dt, 5.0)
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
		if k > 2.0: _step[i] += 1; _bound[i] = 0.0
	a.show(dt)
func _carry(h: float, dt: float) -> void:
	var a: Actor = _binders[0]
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
		if _bear - 2 < _way_back.size() and a.toward(_way_back[_bear - 2], 1.05, dt): _bear += 1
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

## La vie de la ferme en attendant la moisson. Chacun a sa ronde : [où, ce qu'il y fait, combien
## de temps, ce qu'il porte en y allant].
var _way_back: Array = []
class Chore:
	extends RefCounted
	var stops: Array; var next: int = 0; var since: float = -1.0; var way: Array; var arrive: float; var is_off: bool = false; var is_done: bool = false; var pace: float; var leg: int = 0
func _plan() -> void:
	_way_back = [base(6.7, 2.7), base(7.4, 5.2), base(9.4, 6.4), base(11.2, 7.2)]
	var N := &"rien"
	var rounds: Array = [
		# Le semeur longe le carré nu près du maïs.
		[[7.2, 10.6, &"seme", 0.0, false], [7.9, 7.0, &"seme", 0.0, false]],
		# Un sac de la grange à la boulangerie, et retour à vide.
		[[12.0, 6.4, N, 0.0, true], [13.3, 2.0, N, 0.0, true], [13.5, 0.7, N, 0.0, true], [12.3, 0.5, &"pose", 1.4, true], [13.5, 0.7, N, 0.0, false], [13.3, 2.0, N, 0.0, false], [12.0, 6.4, N, 0.0, false], [11.4, 7.3, &"pose", 1.4, false]],
		# Elle désherbe au bord du blé.
		[[6.45, 1.6, &"desherbe", 2.2, false], [6.5, 0.5, &"desherbe", 1.8, false], [6.5, -0.8, &"desherbe", 2.4, false], [6.5, 0.3, &"desherbe", 2.0, false]],
		# Il fend du bois devant la grange.
		[[9.3, 6.9, &"fend", 60.0, false]],
		# Elle cueille du maïs et rapporte son panier.
		[[2.2, 6.0, &"sarcle", 3.0, false], [3.0, 6.0, &"sarcle", 2.6, false], [3.9, 6.0, &"sarcle", 3.2, false], [5.0, 6.0, &"sarcle", 2.8, false]],
		# Il passe voir si les épis sont mûrs.
		[[-1.0, 5.0, &"regarde", 2.0, false], [2.2, 4.95, &"regarde", 2.6, false], [5.0, 5.2, &"regarde", 1.6, false], [2.0, 5.3, N, 0.0, false]],
		# Il jette des bottes sur la meule, puis va causer avec le fendeur.
		[[7.3, 4.3, &"pose", 1.5, false], [8.6, 5.5, N, 0.0, false], [8.75, 6.35, &"cause", 3.5, false], [8.6, 5.5, N, 0.0, false]],
	]
	var starts: Array = [[7.4, 9.6], [12.1, 5.9], [6.45, 2.3], [9.3, 6.9], [1.0, 6.0], [-2.4, 5.0], [8.0, 4.9]]
	var people: Array = _mowers + _binders + [_bearer]
	for i: int in 7:
		var c := Chore.new(); c.stops = rounds[i]; c.pace = [0.75, 1.05, 0.8, 1.0, 1.0, 0.8, 0.95][i]
		var goal: Vector2 = at(-5.9, lane(i)) if i < 4 else (at(-5.3, -4.0 + (i - 4) * 0.8) if i < 6 else at(-5.6, -4.6))
		c.way = [[base(7.0, 6.2), base(6.9, 4.9), goal], [base(12.0, 5.6), base(9.0, 5.9), base(7.0, 4.9), goal], [goal], [base(7.3, 5.2), goal], [base(6.9, 5.4), goal], [base(5.4, 5.3), base(6.9, 5.0), goal], [base(7.0, 4.8), goal]][i]
		c.arrive = HARVEST + ([INF, INF, INF, 0.2, 2.0, INF, INF][i] as float)
		(people[i] as Actor).place = base(starts[i][0], starts[i][1]); _chores.append(c)
	var wood := StandardMaterial3D.new(); wood.albedo_color = Color(0.40, 0.29, 0.18); wood.roughness = 1.0
	for i: int in 9:
		var m := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.075 if i else 0.15; cy.bottom_radius = cy.top_radius; cy.height = 0.4 if i else 0.24; cy.radial_segments = 10
		m.mesh = cy; m.material_override = wood; _scene.add_child(m)
		var p: Vector2 = base(9.75, 6.9) if i == 0 else base(9.9 + 0.17 * ((i - 1) % 4) + 0.08 * ((i - 1) / 4), 6.1)
		var g: Vector3 = MapSpace.to_scene(p) + Vector3.UP * maxf(_scene._map_display.surface_height(p), 0.0)
		m.position = g + Vector3.UP * (0.12 if i == 0 else 0.08 + 0.13 * ((i - 1) / 4))
		if i > 0: m.global_basis = Basis(_ground_plan.basis.orthonormalized() * Vector3(1, 0, 0), PI * 0.5)
	_seeds = CPUParticles3D.new(); var q := SphereMesh.new(); q.radius = 0.014; q.height = 0.028; q.radial_segments = 6; q.rings = 3
	var gold := StandardMaterial3D.new(); gold.albedo_color = Color(0.93, 0.78, 0.4); q.material = gold
	_seeds.mesh = q; _seeds.amount = 26; _seeds.lifetime = 0.55; _seeds.emitting = false; _seeds.spread = 26.0; _seeds.initial_velocity_min = 0.9; _seeds.initial_velocity_max = 1.7; _seeds.gravity = Vector3(0, -5, 0); _seeds.local_coords = false
	_scene.add_child(_seeds)
## Vrai tant qu'il a autre chose à faire que moissonner.
func _busy(i: int, t: float, dt: float) -> bool:
	var c: Chore = _chores[i]
	if c.is_done: return false
	var a: Actor = (_mowers + _binders + [_bearer])[i]
	var stop: Array = c.stops[c.next]
	if not c.is_off:
		var far: float = 0.0; var from: Vector2 = a.place
		for p: Vector2 in c.way: far += from.distance_to(p); from = p
		if t + far / 1.2 >= c.arrive: c.is_off = true; a.put(&"carry", 0.0); a.put(&"cargo", -1); a.put(&"held", -1); _seeds.emitting = false if i == 0 else _seeds.emitting
	if c.is_off:
		if i < 4 and c.leg >= c.way.size() - 1: a.put(&"held", 2)
		if a.toward(c.way[c.leg], 1.2, dt): c.leg += 1
		c.is_done = c.leg >= c.way.size()
		a.ease_to(Vector4(0.35, 0.5, -0.05, 0) if i < 4 and c.leg >= c.way.size() - 1 else Vector4.ZERO, Vector4(0.2, 0.4, 0.4, 0.4), Vector2.ZERO, 1.0 if i < 4 and c.leg >= c.way.size() - 1 else 0.0, dt, 6.0)
		a.show(dt); return true
	var is_there: bool = a.toward(base(stop[0], stop[1]), c.pace, dt)
	a.put(&"carry", 1.0 if stop[4] else 0.0); a.put(&"cargo", Goods.FOOD if stop[4] else -1)
	if stop[2] == &"seme":
		# La main plonge dans le sac, puis lance en arc de cercle.
		var beat: float = fposmod(t * 0.75, 1.0); var cast: float = smoothstep(0.45, 0.8, beat) - smoothstep(0.85, 1.0, beat) * 0.6
		a.ease_to(Vector4(lerpf(0.5, 1.15, cast), 0.75, -0.06, lerpf(0.35, -0.6, cast)), Vector4(lerpf(0.75, -0.35, cast), 0.7, lerpf(0.9, 0.1, cast), 1.1), Vector2.ZERO, 1.0, dt, 12.0)
		var b: Transform3D = a.body.global_transform.orthonormalized()
		_seeds.global_position = b * Vector3(0.3, 0.5, 0.12); _seeds.direction = b.basis * Vector3(0.7, 0.25, 0.6); _seeds.emitting = beat > 0.55 and beat < 0.85
	elif not is_there: a.ease_to(Vector4.ZERO, Vector4.ZERO, Vector2.ZERO, 0.0, dt, 6.0)
	if is_there:
		c.since = maxf(c.since, 0.0) + dt
		var k: float = c.since
		match stop[2]:
			&"pose": a.ease_to(Vector4(1.0, 1.0, -0.55, 0), Vector4(0.3, 0.3, 0.2, 0.2), Vector2(0, 0.5), 1.0, dt, 5.0)
			&"desherbe", &"sarcle":
				a.face(base(5.0, stop[1]) if stop[2] == &"desherbe" else base(stop[0], 9.0)); var pull: float = 0.5 + 0.5 * sin(k * 3.4)
				a.ease_to(Vector4(lerpf(0.95, 0.6, pull), 0.8, lerpf(-0.95, -0.7, pull), 0.15), Vector4(0.3, 0.4, 0.2, 0.3), Vector2(0, 0.9), 1.0, dt, 7.0)
			&"cueille":
				a.face(base(stop[0], 9.0)); var reach: float = 0.5 - 0.5 * cos(k * 3.0)
				a.ease_to(Vector4(lerpf(0.6, 1.6, reach), 0.7, -0.12, 0.1 * sin(k)), Vector4(0.4, 0.5, 0.5, 1.0), Vector2.ZERO, 1.0, dt, 8.0)
			&"regarde":
				a.face(base(stop[0], 0.0))
				a.ease_to(Vector4(0.95 + 0.1 * sin(k * 1.8), 0.1, -0.3, 0.1), Vector4(0.2, 0.1, 0.3, 0.2), Vector2(0, 0.25), 1.0, dt, 4.0)
			&"cause":
				a.face(base(9.3, 6.9))
				a.ease_to(Vector4(0.7 + 0.35 * sin(k * 2.6), 0.35, 0.03, 0.08 * sin(k * 1.3)), Vector4(0.1, 0.5, 1.0, 1.2), Vector2.ZERO, 1.0, dt, 6.0)
			&"fend":
				a.face(base(9.75, 6.9)); a.put(&"held", 0); var beat2: float = fposmod(k * 0.5, 1.0)
				var up: float = smoothstep(0.1, 0.6, beat2) - smoothstep(0.66, 0.76, beat2)
				a.ease_to(Vector4(lerpf(0.75, 2.6, up), lerpf(0.8, 2.5, up), lerpf(-0.42, 0.08, up), 0), Vector4(0.45, 0.45, 0.1, 0.1), Vector2(0, lerpf(0.4, 0.0, up)), 1.0, dt, 16.0)
		if k >= stop[3] or (stop[2] == &"cause" and _chores[3].is_off): c.since = -1.0; c.next = (c.next + 1) % c.stops.size()
	a.show(dt); return true

## Rien ne pousse dans le blé avant le blé : ôte les touffes d'herbe du champ nu.
func _weed(scene: MatchScene) -> void:
	var into: Transform3D = _ground_plan.affine_inverse(); var gone: int = 0
	for n: MultiMeshInstance3D in scene.find_children("*", "MultiMeshInstance3D", true, false):
		if n.multimesh == null: continue
		var there: Transform3D = into * n.global_transform
		for i: int in n.multimesh.instance_count:
			var t: Transform3D = n.multimesh.get_instance_transform(i); var p: Vector3 = there * t.origin
			if absf(p.x) < 5.9 and absf(p.z + 0.5) < 5.3: n.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), t.origin)); gone += 1
	print("ok touffes ", gone)
