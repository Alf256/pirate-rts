extends "/home/user/scratch/stage.gd"
## Le trappeur : l'approche, le tir, le dépeçage, le retour au camp.
var a: Actor; var b: Actor; var boar: Beast; var young: Array = []; var fowls: Array = []
var hide: MeshInstance3D; var roll: MeshInstance3D; var ropes: Array = []
var fired: bool = false; var guns: Dictionary = {}
const SHOT: float = 5.2
const KNIFE: float = 8.6
const LIFT: float = 15.2
## Du premier coup de couteau à la dernière bande de peau.
const FLAY: float = LIFT - KNIFE - 1.4
var sheet: MeshInstance3D
func apply(_s: MatchScene) -> void: pass
func begin(s: MatchScene, c: MatchCamera) -> void:
	scene = s; cam = c; origin = s._map.all_ports()[15] + Vector2(41.4, 18.1)
	for h: Node in s.find_children("*", "", true, false):
		if h is Herd: h.visible = false
	for i: int in s._map.forest().near(at(-4.5, 13.0), 4.5): s._map_display._remove_tree(i, false)
	var F: int = Faction.FRENCH
	a = Actor.new(s, F, 0, at(-8.6, 9.3)); b = Actor.new(s, F, 1, at(-9.4, 9.9))
	boar = beast("deer", 0.3, 1.2, 0.9, 0.42, at(-1.2, 10.9), 0.9)
	young = [beast("deer", 0.24, 1.2, 0.9, 0.42, at(-0.1, 11.7), 0.1), beast("deer", 0.21, 1.2, 0.9, 0.42, at(0.1, 10.5), 2.4)]
	fowls = [beast("fowl", 0.7, 0.12, 0.1, 0.1, at(-2.6, 12.4), 0.4), beast("fowl", 0.7, 0.12, 0.1, 0.1, at(-2.0, 12.8), 1.9), beast("fowl", 0.65, 0.12, 0.1, 0.1, at(-3.0, 12.9), -0.8)]
	roll = rod(0.068, 0.4, Color(0.62, 0.34, 0.17)); roll.visible = false
	var plane := PlaneMesh.new(); plane.size = Vector2.ONE; sheet = MeshInstance3D.new(); sheet.mesh = plane; sheet.material_override = paint(Color(0.86, 0.74, 0.58)); (sheet.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED; sheet.visible = false; s.add_child(sheet)
	for i: int in 2:
		var e: MeshInstance3D = rod(0.05, 0.404, Color(0.86, 0.74, 0.58)); e.reparent(roll); e.position = Vector3.ZERO; e.visible = i == 0
	for i: int in 2:
		var r: MeshInstance3D = rod(0.073, 0.03, Color(0.66, 0.52, 0.32)); r.visible = false; ropes.append(r)
func step(t: float, dt: float) -> void:
	drift(dt); _boars(t, dt); _hunter(t, dt); _mate(t, dt)
	var p: Vector2 = at(-4.6, 10.4).lerp(at(-2.6, 10.6), smoothstep(5.5, 9.0, t)).lerp(at(-3.6, 9.4), smoothstep(LIFT + 1.0, LIFT + 5.0, t))
	look(p, lerpf(5.2, 3.9, smoothstep(6.0, 9.5, t)) + smoothstep(LIFT, LIFT + 5.0, t) * 1.0)
func _boars(t: float, dt: float) -> void:
	boar.graze = smoothstep(0.0, 0.5, 0.75 + 0.5 * sin(t * 1.4)) if t < 4.2 else maxf(boar.graze - dt * 3.0, 0.0)
	if t > SHOT + 0.08: boar.dead = minf(boar.dead + dt / 0.65, 1.0)
	boar.to(boar.place, 0.0, dt)
	for i: int in 2:
		var y: Beast = young[i]
		y.graze = 0.9 if t < SHOT else 0.0
		if t > SHOT + 0.15 + i * 0.12: y.to(at(9.0, 11.5 + i * 1.6), 3.4, dt)
		else: y.to(y.place, 0.0, dt)
		y.show(self, dt)
	for i: int in 3:
		var f: Beast = fowls[i]
		if t > SHOT + 0.1 * i: f.to(at(-6.0 + i, 18.0), 2.6, dt)
		else:
			f.graze = smoothstep(0.2, 0.6, sin(t * 5.0 + i * 2.0)); f.to(f.place, 0.0, dt)
		f.show(self, dt)
	boar.body.set_instance_shader_parameter(&"flay", clampf((t - KNIFE) / FLAY, 0.0, 1.0))
	if t < LIFT + 0.75: boar.show(self, dt)
var carried_from: Transform3D
func _hunter(t: float, dt: float) -> void:
	var beside: Vector2 = boar.place + RIGHT * -0.12 + DOWN * 0.52
	if t < 3.6:
		a.toward(at(-5.4, 9.5), 0.95, dt); a.put(&"held", 4)
		a.ease_to(Vector4(-0.5, 0.1, -0.02, 0), Vector4(0.2, 0.5, 1.25, 1.05), Vector2(0, 0.85), 1.0, dt)
	elif t < SHOT + 1.0:
		a.face(boar.place)
		var kick: float = exp(-(t - SHOT) * 7.0) if t >= SHOT else 0.0
		a.ease_to(Vector4(-0.1, 1.0, kick * 0.16, 0.0), Vector4(0.5, 0.6, 1.9, 0.45), Vector2(1, 0), 1.0, dt, 20.0 if kick > 0.2 else 6.0)
	elif t < KNIFE:
		a.toward(beside, 2.0, dt)
		a.ease_to(Vector4(-0.5, 0.1, 0.0, 0), Vector4(0.2, 0.5, 1.25, 1.05), Vector2.ZERO, 1.0, dt)
	elif t < LIFT:
		a.toward(beside, 2.0, dt); a.face(boar.place)
		var k: float = t - KNIFE
		var saw: float = sin(k * 9.0) * 0.2; var pull: float = smoothstep(0.55, 0.9, sin(k * 1.7))
		a.ease_to(Vector4(0.75 + saw + pull * 0.5, 0.65 - saw * 0.4 + pull * 0.9, -0.62 + pull * 0.35, 0.22 * sin(k * 1.7)), Vector4(0.45, 0.3, 0.25, 0.3), Vector2(1, 0), 1.0, dt, 14.0)
	elif t < LIFT + 1.5:
		var k: float = t - LIFT
		if k < 0.6: a.ease_to(Vector4(0.9, 0.9, -0.95, 0), Vector4(0.3, 0.3, 0.1, 0.1), Vector2(0, 1), 1.0, dt, 9.0)
		else: a.ease_to(Vector4(2.5, 2.4, -0.2, 0), Vector4(0.2, 0.2, 1.45, 1.4), Vector2.ZERO, 1.0, dt, 6.0)
	else:
		a.toward(at(-7.6, 6.0), 1.05, dt)
		a.ease_to(Vector4(2.5, 2.4, -0.2, 0), Vector4(0.2, 0.2, 1.45, 1.4), Vector2.ZERO, 1.0, dt, 6.0)
	_gun(a, 0.0 if t < 3.7 else (1.0 if t < SHOT + 1.0 else (0.0 if t < KNIFE - 0.4 else 2.0)), dt)
	a.show(dt)
	if t >= SHOT and not fired:
		fired = true
		var way: Vector2 = a.place.direction_to(boar.place)
		var muzzle: Vector3 = up(a.place + way * 0.52) + Vector3.UP * 0.42
		var ahead := Vector3(way.x, 0, way.y)
		smoke(muzzle, ahead, 8, 0.11, 1.9, Color(0.93, 0.92, 0.88, 0.8)); smoke(up(a.place + way * 0.15) + Vector3.UP * 0.45, ahead * 0.2, 2, 0.06, 1.0, Color(0.93, 0.92, 0.88, 0.7))
		smoke(muzzle, ahead, 2, 0.16, 0.13, Color(1.0, 0.8, 0.35, 1.0))
	# La bête dépecée passe sur ses épaules.
	if t >= LIFT + 0.75:
		var k: float = smoothstep(LIFT + 0.75, LIFT + 1.35, t)
		var body: Transform3D = a.body.global_transform.orthonormalized()
		var bob: float = absf(sin(a.walk.gait.stride)) * 0.02
		if k <= 0.0 or carried_from == Transform3D(): carried_from = boar.body.global_transform
		# Le ventre contre la nuque, les pattes ramenées devant et tenues à deux mains.
		var draped := Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.RIGHT, -PI * 0.5 + 0.45) * Basis.from_scale(Vector3.ONE * 0.26)
		var worn := Transform3D(body.basis * draped, body * (Vector3(-0.09, 0.62 + bob, 0.0) - draped * Vector3(0.0, 1.45, 0.0)))
		var where: Transform3D = carried_from.interpolate_with(worn, k); where.origin += Vector3.UP * sin(k * PI) * 0.15
		boar.body.global_transform = where
		boar.body.set_instance_shader_parameter(&"graze", 0.5 * k)
func _mate(t: float, dt: float) -> void:
	var beside: Vector2 = boar.place + RIGHT * 0.95 + DOWN * -0.1
	if t < 3.9:
		b.toward(at(-6.3, 11.0), 0.95, dt); b.put(&"held", 4)
		b.ease_to(Vector4(-0.5, 0.1, -0.02, 0), Vector4(0.2, 0.5, 1.25, 1.05), Vector2(0, 0.85), 1.0, dt)
	elif t < SHOT + 0.9:
		b.face(boar.place); b.ease_to(Vector4(-0.5, 0.1, 0.0, 0), Vector4(0.2, 0.5, 1.25, 1.05), Vector2(0, 0.7), 1.0, dt)
	elif t < KNIFE + 0.9:
		b.toward(beside, 2.0, dt); b.ease_to(Vector4(-0.5, 0.1, 0.0, 0), Vector4(0.2, 0.5, 1.25, 1.05), Vector2.ZERO, 1.0, dt)
	elif t < LIFT - 0.3:
		# Il roule la peau pendant que l'autre la détache.
		b.toward(beside, 2.0, dt); b.face(boar.place)
		var k: float = t - KNIFE - 0.9
		b.ease_to(Vector4(0.9 + 0.22 * sin(k * 5.0), 0.9 + 0.22 * sin(k * 5.0 + 0.6), -0.6, 0), Vector4(0.25, 0.25, 0.35, 0.35), Vector2(1, 0), 1.0, dt, 12.0)
		var g: float = clampf((k - 0.2) / (FLAY - 0.9), 0.0, 1.0)
		roll.visible = g > 0.02
		var body: Transform3D = b.body.global_transform.orthonormalized()
		_lay(Transform3D(body.basis * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.3 + 0.7 * g, 0.75 + 0.25 * g, 0.3 + 0.7 * g)), body * Vector3(0.36, 0.1 * g + 0.02, 0)), g >= 1.0)
		_stretch(g)
	else:
		var k: float = t - LIFT + 0.3
		if k < 0.6: b.ease_to(Vector4(0.9, 0.9, -0.95, 0), Vector4(0.3, 0.3, 0.1, 0.1), Vector2(0, 1), 1.0, dt, 9.0)
		else: b.ease_to(Vector4(2.45, 0.25, -0.08, 0), Vector4(0.2, 0.1, 1.35, 0.2), Vector2.ZERO, 1.0, dt, 6.0)
		if k > 2.1: b.toward(at(-6.9, 6.9), 1.05, dt)
		var u: float = smoothstep(0.6, 1.25, k)
		var body: Transform3D = b.body.global_transform.orthonormalized()
		_lay(Transform3D(body.basis * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3(0, 0, 1), u * 1.5), body * (Vector3(0.36, 0.12, 0).lerp(Vector3(-0.02, 0.67, 0.13), u) + Vector3(0.12, 0.1, 0) * sin(u * PI))), true)
	_gun(b, 0.0 if t < KNIFE + 0.6 else 2.0, dt)
	if t >= LIFT - 0.3: sheet.visible = false
	b.show(dt)
func _lay(where: Transform3D, is_tied: bool) -> void:
	roll.global_transform = where
	for i: int in 2:
		(ropes[i] as MeshInstance3D).visible = is_tied and roll.visible; (ropes[i] as MeshInstance3D).global_transform = where.translated_local(Vector3(0, -0.11 + 0.22 * i, 0))

## Il épaule, abaisse ou passe son fusil dans le dos sans à-coup.
func _gun(who: Actor, how: float, dt: float) -> void:
	var now: float = move_toward(guns.get(who, how), how, dt * 2.6)
	guns[who] = now; who.put(&"act_gun", now)

## La peau qui vient de se détacher, tendue entre la bête et le rouleau.
func _stretch(g: float) -> void:
	sheet.visible = g > 0.03 and g < 1.0
	var from: Vector3 = up(boar.place + RIGHT * lerpf(-0.2, 0.22, g)) + Vector3.UP * 0.12
	var to: Vector3 = roll.global_position
	var along: Vector3 = to - from
	var across: Vector3 = along.cross(Vector3.UP).normalized()
	var top: Vector3 = across.cross(along).normalized()
	sheet.global_transform = Transform3D(Basis(along, top, across * 0.36), (from + to) * 0.5)
