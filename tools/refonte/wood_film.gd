extends "/home/user/scratch/stage.gd"
## Le bûcheron : il marche jusqu'à l'arbre, l'abat, l'ébranche et rapporte le tronc.
var a: Actor; var tree: MeshInstance3D; var stand: Transform3D; var root: Vector2; var fall: Vector2
var log: MeshInstance3D; var ends: Array = []; var stump: MeshInstance3D
var hits: int = 0; var shudder: float = 0.0; var landed: bool = false; var chips: Array = []
const KIND: StringName = &"jungle_tree"
const CHOP: float = 3.4
const BEAT: float = 0.82
const CREAK: float = 8.4
const DOWN_AT: float = 10.3
const LIFT: float = 13.6
func apply(_s: MatchScene) -> void: pass
func begin(s: MatchScene, c: MatchCamera) -> void:
	scene = s; cam = c; origin = s._map.all_ports()[15] + Vector2(41.4, 18.1)
	for h: Node in s.find_children("*", "", true, false):
		if h is Herd: h.visible = false
	root = at(-2.4, 11.2)
	for i: int in s._map.forest().near(root + DOWN * 1.5, 6.0): s._map_display._remove_tree(i, false)
	tree = MeshInstance3D.new(); tree.mesh = Vegetation._meshes[KIND]; tree.material_override = Vegetation.material()
	stand = Transform3D(Basis.from_scale(Vector3.ONE * 1.5), up(root))
	s.add_child(tree); tree.global_transform = stand
	fall = (RIGHT * 0.95 - DOWN * 0.3).normalized()
	a = Actor.new(s, Faction.FRENCH, 1, root + RIGHT * -5.5 - DOWN * 3.2)
	log = rod(0.085, 1.15, Color(0.36, 0.25, 0.16)); log.visible = false
	for i: int in 2:
		var e: MeshInstance3D = rod(0.078, 0.012, Color(0.86, 0.68, 0.42)); e.visible = false; ends.append(e)
	stump = rod(0.09, 0.12, Color(0.4, 0.28, 0.18)); stump.visible = false; stump.global_position = up(root) + Vector3.UP * 0.04
	var top: MeshInstance3D = rod(0.08, 0.01, Color(0.86, 0.68, 0.42)); top.visible = false; top.reparent(stump); top.position = Vector3(0, 0.062, 0); top.visible = true
func step(t: float, dt: float) -> void:
	_fly(dt)
	var spot: Vector2 = root - RIGHT * 0.1 + DOWN * 0.5
	spot = root + (DOWN * 0.72 - RIGHT * 0.42)
	shudder = maxf(shudder - dt * 3.2, 0.0)
	a.put(&"held", 0 if t < LIFT - 0.4 else -1)
	var on_shoulder := Vector4(1.0, 0.0, 0.0, 0)
	if t < CHOP:
		a.toward(spot, maxf(1.5, a.place.distance_to(spot) / maxf(CHOP - 0.3 - t, 0.05)) if t < CHOP - 0.3 else 1.5, dt)
		a.ease_to(Vector4(0.62, 0, 0, 0), Vector4(0.1, 0, 1.75, 0), Vector2.ZERO, 1.0, dt)
	elif t < CREAK: _chop(t - CHOP, root, dt)
	elif t < DOWN_AT + 0.4:
		a.toward(spot + DOWN * 0.7 - RIGHT * 0.5, 1.6, dt, false); a.face(root + fall)
		a.ease_to(Vector4(0.3, 0.5, 0.06, 0), Vector4(0.1, 0.2, 0.4, 0.3), Vector2.ZERO, 1.0, dt)
	elif t < LIFT - 0.4:
		var along: float = 0.7 if t < 12.0 else 1.5
		var place: Vector2 = root + fall * along + DOWN * 0.62
		if a.toward(place, 1.7, dt): _chop(t, root + fall * along, dt)
		else: a.ease_to(Vector4(0.62, 0, 0, 0), Vector4(0.1, 0, 1.75, 0), Vector2.ZERO, 1.0, dt)
	elif t < LIFT + 1.5:
		var there: bool = a.toward(root + fall * 0.95 + DOWN * 0.42, 1.6, dt)
		if there: a.yaw = lerp_angle(a.yaw, -(-DOWN).angle(), 1.0 - exp(-9.0 * dt))
		var k: float = t - LIFT
		if k < 0.75: a.ease_to(Vector4(0.9, 0.9, -0.95, 0), Vector4(0.2, 0.2, 0.1, 0.1), Vector2(0, 1), 1.0, dt, 9.0)
		else: a.ease_to(Vector4(2.45, 0.5, -0.12, 0), Vector4(0.25, 0.1, 1.35, 0.3), Vector2.ZERO, 1.0, dt, 6.0)
	else:
		a.toward(root + RIGHT * -5.5 - DOWN * 3.2, 1.0, dt)
		a.ease_to(Vector4(2.45, 0.4, -0.12, 0), Vector4(0.25, 0.1, 1.35, 0.3), Vector2.ZERO, 1.0, dt, 6.0)
	a.show(dt)
	_tree(t, dt)
	look(root + (RIGHT * -0.6 - DOWN * 1.2) + RIGHT * smoothstep(CREAK, DOWN_AT, t) * 0.9 - (RIGHT * 1.8 + DOWN * 0.9) * smoothstep(LIFT + 1.5, LIFT + 5.0, t), 5.2)
## Il arme loin derrière, frappe d'un coup sec, et la hache reste un instant dans le bois.
func _chop(k: float, target: Vector2, dt: float) -> void:
	a.yaw = -a.place.angle_to_point(target)
	var beat: float = fposmod(k / BEAT, 1.0)
	var wound: float = smoothstep(0.12, 0.6, beat) - smoothstep(0.7, 0.8, beat)
	a.ease_to(Vector4(0.85 + wound * 0.75, 0.95 + wound * 0.65, -0.24 + wound * 0.32, lerpf(-0.45, 1.25, wound)), Vector4(0.3, 0.65, wound * 0.5, wound * 0.35), Vector2(0, 0.25 * (1.0 - wound)), 1.0, dt, 26.0)
	var n: int = int(k / BEAT + 0.22)
	if n != hits:
		hits = n; shudder = 1.0
		spray(up(target) + Vector3.UP * 0.3, Color(0.88, 0.7, 0.42), 7, 1.0)
func _tree(t: float, _dt: float) -> void:
	var axis: Vector3 = MapSpace.to_scene(fall).cross(Vector3.UP).normalized() * -1.0
	var angle: float = 0.0
	if t < CREAK: angle = 0.018 * shudder * sin(t * 42.0) + 0.012 * maxf(t - 6.5, 0.0)
	else:
		var k: float = clampf((t - CREAK) / (DOWN_AT - CREAK), 0.0, 1.0)
		angle = lerpf(0.023, 1.47, pow(k, 3.2)); stump.visible = true
		if k >= 1.0: angle += 0.07 * exp(-(t - DOWN_AT) * 5.0) * -absf(sin((t - DOWN_AT) * 11.0))
	if t >= DOWN_AT and not landed:
		landed = true
		for i: int in 5: puff("smoke_burst", up(root + fall * (0.6 + i * 0.55)) + Vector3.UP * 0.1, 0.05, Color(0.66, 0.58, 0.42, 0.35), 5)
		for i: int in 4: spray(up(root + fall * (1.2 + i * 0.45)) + Vector3.UP * 0.35, Color(0.3, 0.48, 0.12), 12, 1.3)
	var turned := Basis(axis, angle)
	tree.global_transform = Transform3D(turned * stand.basis, stand.origin + Vector3.UP * (0.1 if t > CREAK else 0.0))
	# Ébranché : le feuillage part, le tronc reste.
	var gone: float = smoothstep(11.6, 13.0, t)
	if gone > 0.0:
		tree.global_transform = tree.global_transform.scaled_local(Vector3.ONE * maxf(1.0 - gone, 0.001)); tree.visible = gone < 0.98
	log.visible = t > 11.6
	var lying := Transform3D(Basis(axis, PI * 0.5), up(root + fall * 0.95) + Vector3.UP * 0.1)
	var where: Transform3D = lying
	if t > LIFT + 0.75:
		var u: float = smoothstep(LIFT + 0.75, LIFT + 1.4, t)
		var body: Transform3D = a.body.global_transform.orthonormalized()
		var bob: float = absf(sin(a.walk.gait.stride)) * 0.02
		var held := Transform3D(body.basis * Basis(Vector3(0, 0, 1), PI * 0.5 + 0.12), body * Vector3(-0.05, 0.57 + bob, 0.14))
		where = lying.interpolate_with(held, u); where.origin += Vector3.UP * sin(u * PI) * 0.15
	log.global_transform = where
	for i: int in 2:
		(ends[i] as MeshInstance3D).visible = log.visible; (ends[i] as MeshInstance3D).global_transform = where.translated_local(Vector3(0, -0.577 + 1.154 * i, 0))

## Des copeaux, ou des feuilles, qui sautent puis retombent.
func spray(place: Vector3, color: Color, count: int, force: float) -> void:
	for i: int in count:
		var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(0.05, 0.014, 0.032) * randf_range(0.7, 1.3); m.mesh = b; m.material_override = paint(color * randf_range(0.8, 1.15))
		scene.add_child(m); m.global_position = place
		chips.append([m, Vector3(randf_range(-0.8, 0.8), randf_range(0.7, 1.7), randf_range(-0.8, 0.8)) * force, place.y - 0.33, 0.0])
func _fly(dt: float) -> void:
	for c: Array in chips:
		var m: MeshInstance3D = c[0]
		c[3] += dt
		if m.global_position.y > c[2] or c[1].y > 0.0:
			c[1] += Vector3.DOWN * 4.5 * dt; m.global_position += c[1] * dt; m.rotation += Vector3(9, 5, 7) * dt
		m.visible = c[3] < 4.0
