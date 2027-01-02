class_name Trapper
extends LabourHand
## Un trappeur dans son camp (`TrapperCamp`) : il gratte une peau ou surveille, son fusil en main,
## jusqu'à ce qu'une bête l'appelle à la chasse (`Hunt`).

## Son fusil : en travers du corps, en joue, puis en bandoulière dans le dos.
enum Gun { ACROSS, AIMED, SLUNG }

const STROLL: float = 1.1
const AT: float = 0.03
## Il épaule ou range son fusil à cette vitesse.
const GUN_PACE: float = 2.6
## La peau qu'il gratte, étalée devant lui.
const PELT_AHEAD: float = 0.4
const PELT_SIZE := Vector2(0.52, 0.42)
const ACROSS_POSE := Vector4(-0.5, 0.1, 0.0, 0.0)
const ACROSS_ARMS := Vector4(0.2, 0.5, 1.25, 1.05)

var place: Vector2
var yaw: float = 0.0
var pose: WorkPose
var figure: MeshInstance3D
var stroller: Stroller

var _camp: TrapperCamp
var _rank: int
var _time: float
var _gun: float = Gun.ACROSS
var _way: PackedVector2Array = []
var _goal := Vector2.INF
var _pelt: MeshInstance3D


static func create(
	shown: MeshInstance3D, own: Stroller, camp: TrapperCamp, rank: int
) -> Trapper:
	var trapper := Trapper.new()
	trapper.figure = shown
	trapper.stroller = own
	trapper.pose = WorkPose.new(shown)
	trapper.pose.put(&"held", LabourersNode.Task.GUN)
	trapper._camp = camp
	trapper._rank = rank
	trapper._time = rank * 1.7
	trapper.place = camp.post(rank)
	trapper.yaw = rank * 1.3
	camp.hire(trapper)
	return trapper


func advance(delta: float) -> void:
	_time += delta
	if _rank == 0:
		_camp.look_for_game()
	var hunt: Hunt = _camp.hunt
	if hunt != null and hunt.has(self):
		_show_pelt(false)
		hunt.advance(self, delta)
	else:
		stay_busy(delta)
	stroller.go(_camp.on_ground(place), yaw, delta, true)


func way_home(way: Array[Vector3]) -> Array[Vector3]:
	_camp.call_off()
	_show_pelt(false)
	_goal = Vector2.INF
	sling(Gun.SLUNG, INF)
	pose.rest(INF)
	var own: Array[Vector3] = [_camp.on_ground(place)]
	if _camp.path == null:
		own.append_array(way)
	else:
		for point: Vector2 in _camp.way(place, _camp.door()):
			own.append(_camp.on_ground(point))
	return own


## Il va là, par l'ouverture s'il le faut. Vrai quand il y est.
func go_to(goal: Vector2, pace: float, delta: float) -> bool:
	if goal != _goal:
		_goal = goal
		_way = _camp.way(place, goal)
	var left: float = pace * delta
	while not _way.is_empty() and left > 0.0:
		var gap: float = place.distance_to(_way[0])
		if gap > AT:
			turn(MapSpace.to_yaw(place.angle_to_point(_way[0])), delta)
		place = place.move_toward(_way[0], left)
		left -= gap
		if left < 0.0 and place.distance_to(_way[0]) > AT:
			break
		_way.remove_at(0)
	return _way.is_empty()


func turn(wanted: float, delta: float) -> void:
	yaw = lerp_angle(yaw, wanted, 1.0 - exp(-9.0 * delta))


func face(target: Vector2, delta: float) -> void:
	if place.distance_to(target) > AT:
		turn(MapSpace.to_yaw(place.angle_to_point(target)), delta)


func sling(how: Gun, delta: float) -> void:
	_gun = move_toward(_gun, how, GUN_PACE * delta)
	pose.put(&"act_gun", _gun)


## Au pas, le fusil en main. `stoop` : le dos rond du chasseur à l'approche.
func hold_gun(stoop: float, delta: float) -> void:
	sling(Gun.ACROSS, delta)
	pose.hold(ACROSS_POSE, ACROSS_ARMS, Vector2(0.0, stoop), delta, 7.0)


## Sa tâche au camp, entre deux chasses.
func stay_busy(delta: float) -> void:
	if not go_to(_camp.post(_rank), STROLL, delta):
		hold_gun(0.0, delta)
		_show_pelt(false)
		return
	if _rank % 2 == 0:
		# Il monte la garde et se tourne de temps en temps.
		turn(_rank * 1.3 + roundf(sin(_time * 0.21) * 2.0) * 0.8, delta * 0.3)
		sling(Gun.ACROSS, delta)
		pose.hold(
			ACROSS_POSE + Vector4(0.0, 0.0, 0.0, 0.35 * sin(_time * 0.5)), ACROSS_ARMS, Vector2.ZERO, delta, 4.0
		)
		return
	# À genoux, il gratte une peau.
	_show_pelt(true)
	sling(Gun.SLUNG, delta)
	var scrape: float = sin(_time * 4.2) * 0.22
	pose.hold(
		Vector4(0.85 + scrape, 0.7, -0.6 + scrape * 0.2, 0.0), Vector4(0.45, 0.35, 0.25, 0.3),
		Vector2(1, 0), delta, 10.0
	)


func _show_pelt(is_shown: bool) -> void:
	if _pelt == null:
		if not is_shown:
			return
		_pelt = _create_pelt()
		_camp.add(_pelt)
	_pelt.visible = is_shown
	if is_shown:
		var ahead: Vector2 = Vector2.from_angle(-yaw) * PELT_AHEAD
		_pelt.global_transform = Transform3D(
			Basis(Vector3.UP, yaw), _camp.on_ground(place + ahead) + Vector3.UP * 0.02
		)


## Une peau retournée : son cuir clair, bordé de fourrure.
func _create_pelt() -> MeshInstance3D:
	var spread := ArrayMesh.new()
	var fur: Color = _camp.herd.fur() if _camp.herd != null else HideRoll.INSIDE
	for layer: int in 2:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = fur if layer == 0 else HideRoll.INSIDE
		paint.roughness = 0.95
		tool.set_material(paint)
		tool.set_normal(Vector3.UP)
		for corner: int in 24:
			tool.add_vertex(Vector3.UP * layer * 0.012)
			tool.add_vertex(_edge(corner, layer))
			tool.add_vertex(_edge(corner + 1, layer))
		tool.commit(spread)
	var pelt := MeshInstance3D.new()
	pelt.mesh = spread
	pelt.top_level = true
	return pelt


## Le tour de la peau, avec ses quatre pattes.
static func _edge(corner: int, layer: int) -> Vector3:
	var angle: float = corner * TAU / 24.0
	var reach: float = (0.36 + 0.14 * absf(sin(angle * 2.0))) * (1.0 - layer * 0.12)
	return Vector3(cos(angle) * PELT_SIZE.x * reach * 1.6, layer * 0.012, sin(angle) * PELT_SIZE.y * reach * 1.6)
