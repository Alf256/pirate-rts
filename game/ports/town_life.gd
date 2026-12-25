class_name TownLife
extends Node3D
## Vie d'un port et de ses bâtiments : fumée des cheminées et habitants, posés sur
## les repères de chaque modèle (`tools/models`). C'est un décor : on ne sélectionne
## pas ces habitants, et ils ne comptent pas parmi les colons.


## Va et vient sur son chemin, chargé à l'aller.
class Walker:
	extends RefCounted
	var figure: MeshInstance3D
	var stops: Array[Vector3] = []
	var length: float = 0.0
	## Avance sur les autres porteurs du même modèle, en secondes.
	var head_start: float = 0.0


const SMOKE: PackedScene = preload("res://game/ports/chimney_smoke.tscn")
## Zoom au-delà duquel tout cela serait trop petit pour être vu.
const FARTHEST_ZOOM: float = 55.0
## Unités de carte par seconde.
const PACE: float = 0.43
## Radians de la foulée par unité de carte parcourue.
const STRIDE: float = 15.5
## Arrêt à chaque bout du chemin, en secondes.
const REST: float = 2.5
const TURN_SPEED: float = 7.0
## Décalage entre deux habitants, en secondes, pour qu'ils ne bougent pas ensemble.
const PHASE_GAP: float = 2.3
## Part du geste de travail de chaque rôle.
const WORK: Dictionary[StringName, float] = {
	&"merchant": 0.22, &"gardener": 0.8, &"carpenter": 0.9, &"fisher": 0.06,
}
const WORK_PACE: float = 5.0
const HEN: StringName = &"hen"
const GUARD: StringName = &"guard"

var _time: float = 0.0
## Échelle du modèle : ses habitants gardent la taille des colons.
var _scale: float = 1.0
var _walkers: Array[Walker] = []
## Ceux qui restent à leur place, et la direction de leur repère.
var _standing: Dictionary[MeshInstance3D, float] = {}


## Peuple `model`, affiché à l'échelle `model_scale`.
static func animate(model: Node3D, faction: int, model_scale: float) -> void:
	var life := TownLife.new()
	life._scale = model_scale
	model.add_child(life)
	var figures: Node3D = FactionModels.create(FactionModels.RESIDENTS[faction])
	var routes: Dictionary[String, Walker] = {}
	for mark: Node in model.find_children("*_*", "Node3D", true, false):
		var words: PackedStringArray = mark.name.split("_")
		var place: Transform3D = (mark as Node3D).transform
		match words[0]:
			"smoke":
				life._add_smoke(place.origin)
			"stand":
				life._add_standing(figures.find_child(words[1], true, false), place)
			"walk":
				var route: String = words[1] + words[2]
				if not routes.has(route):
					routes[route] = life._add_walker(figures.find_child(words[1], true, false))
				routes[route].stops.append(place.origin)
	for walker: Walker in life._walkers:
		for index: int in walker.stops.size() - 1:
			walker.length += walker.stops[index].distance_to(walker.stops[index + 1])
	figures.free()
	life._process(0.0)


func _process(delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	visible = camera == null or camera.size < FARTHEST_ZOOM
	if not visible:
		return
	_time += delta
	for walker: Walker in _walkers:
		_walk(walker, delta)
	var moment: float = _time
	for figure: MeshInstance3D in _standing:
		_stand(figure, moment)
		moment += PHASE_GAP


func _walk(walker: Walker, delta: float) -> void:
	var pace: float = PACE / _scale
	var trip: float = walker.length / pace
	var moment: float = fmod(_time + walker.head_start, 2.0 * (trip + REST))
	var is_back: bool = moment >= trip + REST
	var travelled: float = minf(fmod(moment, trip + REST), trip) * pace
	var is_moving: bool = travelled < walker.length
	var from_start: float = walker.length - travelled if is_back else travelled
	var figure: MeshInstance3D = walker.figure
	for index: int in walker.stops.size() - 1:
		var from: Vector3 = walker.stops[index]
		var to: Vector3 = walker.stops[index + 1]
		var span: float = from.distance_to(to)
		if from_start <= span or index == walker.stops.size() - 2:
			figure.position = from.lerp(to, minf(from_start / span, 1.0))
			var way: Vector3 = from - to if is_back else to - from
			if is_moving:
				var yaw: float = atan2(-way.z, way.x)
				figure.rotation.y = lerp_angle(figure.rotation.y, yaw, minf(TURN_SPEED * delta, 1.0))
			break
		from_start -= span
	figure.set_instance_shader_parameter(&"walk", float(is_moving))
	figure.set_instance_shader_parameter(&"carry", float(not is_back))
	figure.set_instance_shader_parameter(&"phase", travelled * _scale * STRIDE)


func _stand(figure: MeshInstance3D, moment: float) -> void:
	var yaw: float = _standing[figure]
	if figure.name.begins_with(HEN):
		# Elle picore, puis relève la tête et se tourne.
		var pecking: float = maxf(sin(moment * 0.9), 0.0) * (0.5 + 0.5 * sin(moment * 9.0))
		figure.rotation = Vector3(0.0, yaw + sin(floorf(moment * 0.45) * 2.4) * 1.2, -0.75 * pecking)
	elif figure.name.begins_with(GUARD):
		figure.rotation.y = yaw + sin(moment * 0.35) * 1.3
	else:
		figure.rotation.y = yaw + sin(moment * 0.5) * 0.12
		figure.set_instance_shader_parameter(&"phase", moment * WORK_PACE)


func _add_smoke(place: Vector3) -> void:
	var smoke: CPUParticles3D = SMOKE.instantiate()
	smoke.position = place
	add_child(smoke)


func _add_standing(source: Node, place: Transform3D) -> void:
	var figure: MeshInstance3D = _add_figure(source)
	figure.position = place.origin
	figure.set_instance_shader_parameter(&"work", WORK.get(StringName(source.name), 0.0))
	_standing[figure] = place.basis.get_euler().y


func _add_walker(source: Node) -> Walker:
	var walker := Walker.new()
	walker.figure = _add_figure(source)
	walker.head_start = _walkers.size() * 7.3
	_walkers.append(walker)
	return walker


func _add_figure(source: Node) -> MeshInstance3D:
	var figure: MeshInstance3D = source.duplicate()
	figure.scale = Vector3.ONE * ModelScale.SETTLER / _scale
	add_child(figure, true)
	return figure
