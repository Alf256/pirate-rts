class_name Whaleboat
extends Node3D
## Baleinière : quatre rameurs, un barreur et un harponneur debout à l'avant. Elle rame,
## lance son harpon, traîne le filin et peut chavirer. Du décor : celui qui la montre la
## place, la tourne et lui dit quoi faire ; l'avant est vers +X.

const MODEL: PackedScene = preload("res://assets/models/whaleboat.glb")
## Taille d'un homme, dans les cotes en mètres du canot.
const MAN: float = 1.75
## Place des hommes, puis côté de leur aviron : les rameurs tournent le dos à l'avant.
const ROWERS: Array[Vector4] = [
	Vector4(1.9, -0.40, -0.22, -1.0), Vector4(0.7, -0.40, 0.05, 1.0),
	Vector4(-0.5, -0.40, -0.05, -1.0), Vector4(-1.7, -0.40, 0.22, 1.0),
]
const HARPOONER: Vector3 = Vector3(2.95, 0.28, 0.0)
const STEERSMAN: Vector3 = Vector3(-3.15, 0.0, -0.1)
## Coup d'aviron, en tours du geste par seconde.
const STROKE: float = 6.5
const EASE: float = 3.0
const HAND: Vector3 = Vector3(3.2, 2.1, 0.3)
const BOW: Vector3 = Vector3(4.2, 0.95, 0.0)
const FLIGHT_TIME: float = 0.7
## Hauteur de la trajectoire, par unité de distance.
const ARC: float = 0.12
const THROW_TIME: float = 0.45
const CAPSIZE_TIME: float = 1.5
## Dans l'eau jusqu'aux épaules, autour de la coque retournée.
const SWIMMERS: Array[Vector3] = [
	Vector3(2.4, -1.2, 1.7), Vector3(0.8, -1.2, -1.8), Vector3(-0.9, -1.2, 1.9),
	Vector3(-2.3, -1.2, -1.6), Vector3(3.9, -1.2, -1.1), Vector3(-3.8, -1.2, 0.9),
]
const LINE_COLOR: Color = Color(0.30, 0.22, 0.13)

## Vrai quand on rame ; sinon les avirons s'arrêtent.
var is_rowing: bool = true

var _hull: Node3D
var _crew: Node3D
var _drawings: Array[MultiMesh] = []
var _spray := SeaSpray.new(1)
var _harpoon: Node3D
var _line: MeshInstance3D
var _stroke: float = 0.0
var _aim: float = 0.0
var _is_aiming: bool = false
## Secondes depuis le lancer et depuis le chavirage, ou -1.
var _since_throw: float = -1.0
var _since_capsize: float = -1.0
## Où vole ou tient le harpon, dans le repère du parent.
var _target: Vector3
var _time: float = randf() * TAU


static func create(faction: int) -> Whaleboat:
	var boat := Whaleboat.new()
	boat.scale = Vector3.ONE * ModelScale.WHALEBOAT
	boat._hull = MODEL.instantiate()
	boat.add_child(boat._hull)
	boat._crew = Node3D.new()
	boat.add_child(boat._crew)
	boat._enlist(faction)
	boat.add_child(boat._spray)
	boat._harpoon = _create_harpoon()
	boat._line = _rod(0.035, 0.035, 1.0, LINE_COLOR)
	for part: Node3D in [boat._harpoon, boat._line]:
		part.visible = false
		boat.add_child(part)
	boat.advance(0.0)
	return boat


## Le harponneur lève son arme.
func aim() -> void:
	_is_aiming = true


## Lance le harpon vers un point du repère du parent.
func throw_at(target: Vector3) -> void:
	aim()
	_aim = 1.0
	_since_throw = 0.0
	_target = target


## La baleine harponnée bouge : le harpon et le filin la suivent.
func follow(target: Vector3) -> void:
	_target = target


## Le filin casse ou se détache.
func let_go() -> void:
	_since_throw = -1.0
	_is_aiming = false


func has_struck() -> bool:
	return _since_throw >= FLIGHT_TIME


func capsize() -> void:
	let_go()
	is_rowing = false
	_since_capsize = 0.0


func is_capsized() -> bool:
	return _since_capsize >= 0.0


func _process(delta: float) -> void:
	advance(delta)


func advance(delta: float) -> void:
	_time += delta
	if is_rowing:
		_stroke = fmod(_stroke + STROKE * delta, 4.0 * PI)
	_aim = move_toward(_aim, float(_is_aiming), EASE * delta)
	if _since_throw >= 0.0:
		_since_throw += delta
	if _since_capsize >= 0.0:
		_since_capsize += delta
	_rock()
	_show_crew()
	_show_harpoon()


## Elle avance par à-coups, roule un peu, et se retourne d'un bloc quand elle chavire.
func _rock() -> void:
	var roll: float = sin(_time * 1.3) * 0.05
	var pitch: float = sin(_time * 1.7) * 0.03 + (cos(_stroke * 0.5) * 0.015 if is_rowing else 0.0)
	var height: float = sin(_time * 1.1) * 0.05
	if is_capsized():
		var turned: float = smoothstep(0.0, CAPSIZE_TIME, _since_capsize)
		roll += PI * turned
		height -= sin(turned * PI) * 0.5
		var age: float = _since_capsize / (CAPSIZE_TIME * 1.6)
		var splashes: Array[SeaSpray.Burst] = []
		if age < 1.0:
			splashes.append(SeaSpray.Burst.create(Vector2.ZERO, age, 5.0, 3.5))
		_spray.show_bursts(splashes)
	_hull.transform = Transform3D(Basis.from_euler(Vector3(roll, 0.0, pitch)), Vector3.UP * height)
	_crew.transform = Transform3D.IDENTITY if is_capsized() else _hull.transform


func _enlist(faction: int) -> void:
	var model: Node = FactionModels.SAILORS[FactionLook.of(faction)].instantiate()
	for look: int in ShipCrew.LOOKS:
		var drawing := MultiMesh.new()
		drawing.transform_format = MultiMesh.TRANSFORM_3D
		drawing.use_custom_data = true
		drawing.mesh = (model.find_child("sailor_%d" % look, true, false) as MeshInstance3D).mesh
		drawing.instance_count = SWIMMERS.size() / ShipCrew.LOOKS
		_drawings.append(drawing)
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = drawing
		instance.material_override = FactionModels.material_of(drawing.mesh)
		_crew.add_child(instance)
	model.free()


func _show_crew() -> void:
	for index: int in SWIMMERS.size():
		var drawing: MultiMesh = _drawings[index % ShipCrew.LOOKS]
		drawing.set_instance_transform(index / ShipCrew.LOOKS, place_of(index))
		drawing.set_instance_custom_data(index / ShipCrew.LOOKS, gesture_of(index))


## Les rameurs d'abord, puis le harponneur et le barreur.
func place_of(index: int) -> Transform3D:
	var place: Vector3 = STEERSMAN if index > ROWERS.size() else HARPOONER
	var yaw: float = 0.0
	if index < ROWERS.size():
		place = Vector3(ROWERS[index].x, ROWERS[index].y, ROWERS[index].z)
		yaw = PI
	if is_capsized():
		# Projetés à l'eau, puis tournés vers la coque.
		var there: Vector3 = SWIMMERS[index]
		var fallen: float = smoothstep(0.1, 0.7, _since_capsize / CAPSIZE_TIME)
		place = place.lerp(there, fallen)
		place.y += sin(fallen * PI) * 0.6 + sin(_time * 2.0 + index) * 0.07 * fallen
		yaw = lerp_angle(yaw, atan2(there.z, -there.x * 0.3), fallen)
	return Transform3D(
		Basis(Vector3.UP, yaw).scaled(Vector3.ONE * MAN / ShipCrew.MODEL_HEIGHT), place
	)


## Dans l'ordre de `sailors.gdshader` : marche, travail, avancement, puis tâche.
func gesture_of(index: int) -> Color:
	if is_capsized():
		return Color(0.0, 1.0, fmod(_time * 7.0 + index * 1.9, 8.0 * PI), ShipCrew.Task.SWIM)
	if index < ROWERS.size():
		return Color(ROWERS[index].w, 1.0, _stroke, ShipCrew.Task.ROW)
	if index == ROWERS.size():
		var thrown: float = clampf(_since_throw / THROW_TIME, 0.0, 1.0)
		return Color(0.0, _aim, thrown, ShipCrew.Task.HARPOON)
	return Color(0.0, 1.0, _time, ShipCrew.Task.HELM)


func _show_harpoon() -> void:
	_harpoon.visible = _since_throw >= THROW_TIME * 0.5
	_line.visible = _harpoon.visible
	if not _harpoon.visible:
		return
	var target: Vector3 = transform.affine_inverse() * _target
	var share: float = clampf(_since_throw / FLIGHT_TIME, 0.0, 1.0)
	var rise: float = HAND.distance_to(target) * ARC
	var place: Vector3 = _flight(target, rise, share)
	var before: Vector3 = _flight(target, rise, share - 0.05)
	_harpoon.transform = Transform3D(_along(place - before).orthonormalized(), place)
	# Le bout du filin est à la queue du harpon.
	var knot: Vector3 = place - _harpoon.basis.y * 1.5
	_line.transform = Transform3D(_along(knot - BOW), (knot + BOW) / 2.0)


static func _flight(target: Vector3, rise: float, share: float) -> Vector3:
	return HAND.lerp(target, share) + Vector3.UP * rise * 4.0 * share * (1.0 - share)


## Repère dont l'axe Y suit `way`, sur toute sa longueur.
static func _along(way: Vector3) -> Basis:
	var side: Vector3 = way.cross(Vector3.UP).normalized()
	if side.is_zero_approx():
		side = Vector3.RIGHT
	return Basis(side, way, side.cross(way).normalized())


## La pointe est à l'origine, la hampe derrière.
static func _create_harpoon() -> Node3D:
	var harpoon := Node3D.new()
	for part: Array in [
		[_rod(0.03, 0.03, 1.3, Color(0.42, 0.29, 0.16)), -1.35],
		[_rod(0.02, 0.02, 0.6, Color(0.22, 0.22, 0.24)), -0.45],
		[_rod(0.0, 0.075, 0.2, Color(0.22, 0.22, 0.24)), -0.1],
	]:
		(part[0] as Node3D).position.y = part[1]
		harpoon.add_child(part[0] as Node3D)
	return harpoon


static func _rod(top: float, bottom: float, length: float, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = length
	mesh.radial_segments = 6
	mesh.rings = 1
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh.material = material
	var rod := MeshInstance3D.new()
	rod.mesh = mesh
	return rod
