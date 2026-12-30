extends "/home/user/scratch/stage.gd"
## Le bûcheron : il marche jusqu'à l'arbre, l'abat, l'ébranche et rapporte le tronc.
var a: Actor; var tree: MeshInstance3D; var stand: Transform3D; var root: Vector2; var fall: Vector2
var log: MeshInstance3D; var ends: Array = []; var stump: MeshInstance3D
var hits: int = 0; var shudder: float = 0.0; var landed: bool = false; var chips: Array = []
const TRUNK: float = 0.13
const KIND: StringName = &"jungle_tree"
const CHOP: float = 3.4
const BEAT: float = 0.82
const CREAK: float = 8.4
const DOWN_AT: float = 10.3
const LIMB: float = 11.2
const LIMBS: int = 7
## Pour chaque branche : un pas, deux coups de hache, puis elle tombe.
const EACH: float = 2.05
const SPLIT: float = LIMB + LIMBS * EACH
const LIFT: float = SPLIT + 3.2
var limbs: Array = []; var spare: MeshInstance3D; var spare_ends: Array = []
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
	_part()
	fall = (RIGHT * 0.95 - DOWN * 0.3).normalized()
	a = Actor.new(s, Faction.FRENCH, 1, root + RIGHT * -5.5 - DOWN * 3.2)
	log = rod(0.1, 1.15, Color(0.36, 0.25, 0.16)); log.visible = false
	spare = rod(0.095, 1.15, Color(0.36, 0.25, 0.16)); spare.visible = false
	for i: int in 2:
		var e: MeshInstance3D = rod(0.092, 0.012, Color(0.86, 0.68, 0.42)); e.visible = false; ends.append(e)
		var o: MeshInstance3D = rod(0.087, 0.012, Color(0.86, 0.68, 0.42)); o.visible = false; spare_ends.append(o)
	stump = rod(0.09, 0.12, Color(0.4, 0.28, 0.18)); stump.visible = false; stump.global_position = up(root) + Vector3.UP * 0.04
	var top: MeshInstance3D = rod(0.08, 0.01, Color(0.86, 0.68, 0.42)); top.visible = false; top.reparent(stump); top.position = Vector3(0, 0.062, 0); top.visible = true
func step(t: float, dt: float) -> void:
	_fly(dt)
	var spot: Vector2 = root - RIGHT * 0.1 + DOWN * 0.5
	spot = _spot(root)[0]
	shudder = maxf(shudder - dt * 3.2, 0.0)
	a.put(&"act_axe", smoothstep(CREAK, CREAK + 0.5, t))
	a.put(&"held", 0 if t < LIFT - 0.4 else -1)
	var on_shoulder := Vector4(1.0, 0.0, 0.0, 0)
	if t < CHOP:
		a.toward(spot, maxf(1.5, a.place.distance_to(spot) / maxf(CHOP - 0.3 - t, 0.05)) if t < CHOP - 0.3 else 1.5, dt)
		a.ease_to(Vector4(0.62, 0, 0, 0), Vector4(0.1, 0, 1.75, 0), Vector2.ZERO, 1.0, dt)
	elif t < CREAK: _chop(t - CHOP, root, dt)
	elif t < DOWN_AT + 0.4:
		a.toward(spot - DOWN * 0.85 - RIGHT * 0.35, 1.2, dt, false); a.face(root + fall)
		a.ease_to(Vector4(0.3, 0.5, 0.06, 0), Vector4(0.1, 0.2, 0.4, 0.3), Vector2.ZERO, 1.0, dt)
	elif t < SPLIT: _limb(t, dt)
	elif t < LIFT - 0.4:
		# Il coupe le tronc en deux.
		if a.toward(_spot(root + fall * 1.52)[0], 1.3, dt): _chop(t - SPLIT, root + fall * 1.52, dt)
		else: _shoulder(dt)
	elif t < LIFT + 1.5:
		var there: bool = a.toward(root + fall * 0.95 - DOWN * 0.42, 1.6, dt)
		if there: a.yaw = lerp_angle(a.yaw, -DOWN.angle(), 1.0 - exp(-9.0 * dt))
		var k: float = t - LIFT
		if k < 0.75: a.ease_to(Vector4(0.9, 0.9, -0.95, 0), Vector4(0.2, 0.2, 0.1, 0.1), Vector2(0, 1), 1.0, dt, 9.0)
		else: a.ease_to(Vector4(2.45, 0.5, -0.12, 0), Vector4(0.25, 0.1, 1.35, 0.3), Vector2.ZERO, 1.0, dt, 6.0)
	else:
		a.toward(root + RIGHT * -5.5 - DOWN * 3.2, 1.0, dt)
		a.ease_to(Vector4(2.45, 0.4, -0.12, 0), Vector4(0.25, 0.1, 1.35, 0.3), Vector2.ZERO, 1.0, dt, 6.0)
	a.show(dt)
	_tree(t, dt)
	look(root + (RIGHT * -0.6 - DOWN * 1.2) + RIGHT * (smoothstep(CREAK, DOWN_AT, t) * 0.9 + smoothstep(LIMB - 0.5, LIMB + 1.5, t) * 1.1 - smoothstep(SPLIT, LIFT + 1.0, t) * 1.1) - (RIGHT * 1.8 + DOWN * 0.9) * smoothstep(LIFT + 1.5, LIFT + 5.0, t), 4.6)
## Il arme loin derrière, frappe d'un coup sec, et la hache reste un instant dans le bois.
func _chop(k: float, target: Vector2, dt: float) -> void:
	var beat: float = fposmod(k / BEAT, 1.0)
	var wound: float = smoothstep(0.12, 0.6, beat) - smoothstep(0.7, 0.8, beat)
	var is_down: bool = target != root
	var strike: Array = DOWNWARD if is_down else SIDEWAYS
	var pose: Vector4 = (strike[0] as Vector4).lerp(strike[2], wound); var arms: Vector4 = (strike[1] as Vector4).lerp(strike[3], wound)
	a.ease_to(pose, arms, Vector2(0, (0.4 if is_down else 0.25) * (1.0 - wound)), 1.0, dt, 30.0)
	_stand(target, dt)
	var n: int = int(k / BEAT + 0.22)
	if n != hits:
		hits = n; shudder = 1.0
		spray(up(target) + Vector3.UP * 0.3, Color(0.88, 0.7, 0.42), 7, 1.0)
## Les gestes : bras, buste, torsion ; mains et coudes ; au moment du coup, puis hache levée.
const SIDEWAYS: Array = [Vector4(0.85, -0.2, -0.24, -0.45), Vector4(0.6, 0.7, 0.0, 1.35), Vector4(1.3, 0.4, 0.0, 1.1), Vector4(0.7, 0.5, 0.4, 1.35)]
const DOWNWARD: Array = [Vector4(0.9, -0.1, -0.3, 0.0), Vector4(0.6, 0.7, 0.1, 1.35), Vector4(2.2, 2.6, 0.1, 0.0), Vector4(0.6, 0.6, 0.9, 0.5)]
## Où est le fer au moment du coup, dans son repère : devant, puis à sa droite. Le coup de côté
## va vers la gauche.
const SIDE_EDGE := Vector2(1.74, -1.41)
const DOWN_EDGE := Vector2(2.0, -0.05)
## Le fer entre d'autant dans le bois.
const BITE: float = 0.05
func _spot(target: Vector2) -> Array:
	if target != root:
		var facing: Vector2 = fall.rotated(PI * 0.5)
		if facing.dot(DOWN) < 0.0: facing = -facing
		var yaw: float = -facing.angle()
		return [target - (DOWN_EDGE * ModelScale.TOWNSFOLK).rotated(-yaw), yaw]
	# De face, le tronc est devant lui à gauche.
	var turn: float = -(RIGHT * 0.87 + DOWN * 0.5).angle()
	var blow: Vector2 = Vector2(SIDE_EDGE.y, -SIDE_EDGE.x).normalized().rotated(-turn)
	return [target - blow * (TRUNK - BITE) - (SIDE_EDGE * ModelScale.TOWNSFOLK).rotated(-turn), turn]
func _stand(target: Vector2, dt: float) -> void:
	var where: Array = _spot(target)
	a.toward(where[0], 1.2, dt, false); a.yaw = lerp_angle(a.yaw, where[1], 1.0 - exp(-12.0 * dt))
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
		for i: int in 4: spray(up(root + fall * (1.2 + i * 0.45)) + Vector3.UP * 0.35, Color(0.3, 0.48, 0.12), 12, 1.3)
	var turned := Basis(axis, angle)
	tree.global_transform = Transform3D(turned * stand.basis, stand.origin + Vector3.UP * (0.1 if t > CREAK else 0.0))
	for l: Dictionary in limbs: _drop(l, t)
	tree.visible = t < LIFT - 0.55
	log.visible = not tree.visible; spare.visible = log.visible
	var rest := Transform3D(Basis(axis, PI * 0.5), up(root + fall * 2.15) + Vector3.UP * 0.1)
	spare.global_transform = rest
	for i: int in 2:
		(spare_ends[i] as MeshInstance3D).visible = spare.visible; (spare_ends[i] as MeshInstance3D).global_transform = rest.translated_local(Vector3(0, -0.577 + 1.154 * i, 0))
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

func _shoulder(dt: float) -> void: a.ease_to(Vector4(0.62, 0, 0, 0), Vector4(0.1, 0, 1.75, 0), Vector2.ZERO, 1.0, dt)
## Branche après branche : il se place, frappe deux fois, la regarde tomber.
func _limb(t: float, dt: float) -> void:
	if t < LIMB: a.toward(_beside(0), 1.5, dt); _shoulder(dt); return
	var i: int = mini(int((t - LIMB) / EACH), LIMBS - 1)
	var k: float = t - LIMB - i * EACH
	if k < 0.35 or a.place.distance_to(_beside(i)) > 0.03: a.toward(_beside(i), 1.2, dt, a.place.distance_to(_beside(i)) > 0.4); if a.place.distance_to(_beside(i)) <= 0.4: a.face(root + fall * limbs[i].along)
	if k > 0.3: _chop(k - 0.3, root + fall * limbs[i].along, dt)
	else: a.ease_to(DOWNWARD[0], DOWNWARD[1], Vector2.ZERO, 1.0, dt)
func _beside(i: int) -> Vector2: return _spot(root + fall * (limbs[i].along as float))[0]
func _drop(l: Dictionary, t: float) -> void:
	var m: MeshInstance3D = l.mesh
	var cut: float = LIMB + (l.index as int) * EACH + 0.3 + BEAT * 1.78
	if t < cut: m.global_transform = tree.global_transform; l.from = m.global_transform; return
	if not l.has("cut"):
		l.cut = true; spray(up(root + fall * (l.along as float)) + Vector3.UP * 0.3, Color(0.3, 0.48, 0.12), 14, 1.2)
	# Elle roule de l'autre côté du tronc et y reste.
	var k: float = clampf((t - cut) / 0.9, 0.0, 1.0); k = k * k * (3.0 - 2.0 * k)
	var from: Transform3D = l.from
	var middle: Vector3 = from * (l.middle as Vector3)
	var goal: Vector3 = up(root + fall * (l.pile as float) + DOWN * (0.8 + 0.12 * ((l.index as int) % 3))) + Vector3.UP * 0.16
	var spin := Basis(MapSpace.to_scene(fall).normalized(), k * 0.9) * Basis.from_scale(Vector3(1.0, 1.0 - 0.35 * k, 1.0))
	m.global_transform = Transform3D(spin, middle.lerp(goal, k) + Vector3.UP * sin(k * PI) * 0.12) * Transform3D(Basis(), -middle) * from
## Le tronc d'un côté, les branches en paquets de l'autre : ce sont des pièces séparées du modèle.
func _part() -> void:
	var whole: Mesh = tree.mesh
	var arrays: Array = whole.surface_get_arrays(0); var spots: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]; var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var first: Dictionary = {}; var chief := []
	for i: int in spots.size():
		var key: Vector3 = spots[i].snapped(Vector3.ONE * 0.002)
		if not first.has(key): first[key] = i
		chief.append(first[key])
	for f: int in order.size() / 3:
		var one: int = _chief(chief, order[f * 3])
		for j: int in [1, 2]: chief[_chief(chief, order[f * 3 + j])] = one
	var boxes: Dictionary = {}
	for i: int in spots.size():
		var c: int = _chief(chief, i)
		boxes[c] = (boxes[c] as AABB).expand(spots[i]) if boxes.has(c) else AABB(spots[i], Vector3.ZERO)
	var names: Array = boxes.keys()
	names.sort_custom(func(p: int, q: int) -> bool: return (boxes[p] as AABB).size.y > (boxes[q] as AABB).size.y)
	var trunk: int = names.pop_front()
	names.sort_custom(func(p: int, q: int) -> bool: return (boxes[p] as AABB).get_center().y < (boxes[q] as AABB).get_center().y)
	print("ok branches ", names.size())
	tree.mesh = _piece(whole, arrays, chief, [trunk])
	for n: int in LIMBS:
		var own: Array = names.slice(names.size() * n / LIMBS, names.size() * (n + 1) / LIMBS)
		var m := MeshInstance3D.new(); m.mesh = _piece(whole, arrays, chief, own); m.material_override = Vegetation.material(); scene.add_child(m)
		var middle: Vector3 = m.mesh.get_aabb().get_center()
		limbs.append({"mesh": m, "index": n, "middle": middle, "along": lerpf(1.45, 1.92, n / (LIMBS - 1.0)), "pile": lerpf(1.7, 3.0, n / (LIMBS - 1.0))})
func _chief(chief: Array, i: int) -> int:
	while chief[i] != i: i = chief[i]
	return i
func _piece(whole: Mesh, arrays: Array, chief: Array, own: Array) -> ArrayMesh:
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]; var kept := PackedInt32Array(); var used := PackedVector3Array()
	for f: int in order.size() / 3:
		if _chief(chief, order[f * 3]) in own:
			for j: int in 3: kept.append(order[f * 3 + j]); used.append((arrays[0] as PackedVector3Array)[order[f * 3 + j]])
	var part: Array = arrays.duplicate(); part[Mesh.ARRAY_INDEX] = kept
	var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, part, [], {}, (whole as ArrayMesh).surface_get_format(0) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if whole is ArrayMesh else 0)
	var box := AABB(used[0], Vector3.ZERO)
	for u: Vector3 in used: box = box.expand(u)
	mesh.custom_aabb = box
	return mesh
