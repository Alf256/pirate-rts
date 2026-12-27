class_name FishingCrew
extends Node3D
## Les deux pêcheurs d'une barque : l'un à la barre, l'autre au filet. Du décor.

## Agrandissement des modèles de barque, que suivent les places à bord.
const BOAT: float = 1.43
const MAN: float = 2.5
const STEERSMAN: Vector3 = Vector3(-3.0, 0.75, 0.0)
const FISHER: Vector3 = Vector3(1.9, 0.75, 0.25)
const HAUL_SPEED: float = 5.0

var is_hauling: bool = false

var _drawings: Array[MultiMesh] = []
var _time: float = randf() * TAU


static func board(model: Node3D, faction: int) -> FishingCrew:
	var crew := FishingCrew.new()
	crew.scale = Vector3.ONE * BOAT
	model.add_child(crew)
	var sailors: Node = FactionModels.SAILORS[FactionLook.of(faction)].instantiate()
	for index: int in 2:
		var drawing := MultiMesh.new()
		drawing.transform_format = MultiMesh.TRANSFORM_3D
		drawing.use_custom_data = true
		drawing.mesh = (sailors.find_child("sailor_%d" % index, true, false) as MeshInstance3D).mesh
		drawing.instance_count = 1
		var place: Vector3 = [STEERSMAN, FISHER][index]
		drawing.set_instance_transform(0, Transform3D(
			Basis(Vector3.UP, -PI / 2.0 * index).scaled(Vector3.ONE * MAN / ShipCrew.MODEL_HEIGHT), place
		))
		crew._drawings.append(drawing)
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = drawing
		instance.material_override = FactionModels.material_of(drawing.mesh)
		crew.add_child(instance)
	sailors.free()
	crew._process(0.0)
	return crew


## Dans l'ordre de `sailors.gdshader` : marche, travail, avancement, puis tâche.
func _process(delta: float) -> void:
	_time = fmod(_time + delta, ShipCrew.PHASE_LOOP)
	_drawings[0].set_instance_custom_data(0, Color(0.0, 1.0, _time, ShipCrew.Task.TILLER))
	_drawings[1].set_instance_custom_data(0, Color(
		0.0, 1.0, fmod(_time * HAUL_SPEED, ShipCrew.PHASE_LOOP) if is_hauling else _time,
		ShipCrew.Task.HAUL if is_hauling else ShipCrew.Task.LOOKOUT
	))
