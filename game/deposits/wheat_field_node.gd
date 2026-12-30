class_name WheatFieldNode
extends Node3D
## Le champ de blé qui vient avec un moulin, grand comme celui de la ferme et récolté avec lui.
## Il ne rapporte rien de plus : c'est un décor.

const MODEL: PackedScene = preload("res://assets/models/wheat_field.glb")

var _field: FieldWork
var _reapers := FieldCrew.new()
var _helpers := FieldCrew.new()


## `turn` : le quart de tour du champ de la ferme. À placer au milieu du blé.
func setup(center: Vector2, turn: float, ground: Callable) -> void:
	var model: Node3D = create_model()
	model.rotation.y = -turn
	add_child(model)
	_field = FieldWork.create(
		self, model.get_node(^"Plants") as FieldPlants, 0, center, turn, ground
	)
	_reapers.settle_in(_field, 0, ground)
	_helpers.settle_in(_field, LabourersNode.TEAM, ground)
	for crew: FieldCrew in [_reapers, _helpers]:
		crew.set_process(false)
		add_child(crew)


## Les sillons et leur blé, à l'échelle du jeu.
static func create_model() -> Node3D:
	var model: Node3D = FactionModels.create(MODEL)
	model.scale = Vector3.ONE * ModelScale.DEPOSIT
	FieldPlants.plant_in(model, true).name = &"Plants"
	return model


## Quatre paysans, dont deux moissonnent, puis un de plus par niveau de la ferme.
func show_workers(faction: int, level: int, is_rest: bool, path: FarmPath) -> void:
	_field.path = path
	_reapers.show_crew(faction, LabourersNode.TEAM, is_rest, path)
	_helpers.show_crew(faction, level - 1, is_rest, path)


## Le blé mûrit en même temps que le maïs.
func show_share(share: float) -> void:
	_field.cycle.share = share
	_field.show()


func crews() -> Array[FieldCrew]:
	return [_reapers, _helpers]


func field() -> FieldWork:
	return _field
