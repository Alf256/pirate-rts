class_name WheatFieldNode
extends Node3D
## Le champ de blé qui vient avec un moulin, grand comme celui de la ferme et moissonné comme lui.
## Il ne rapporte rien de plus : c'est un décor.

const MODEL: PackedScene = preload("res://assets/models/wheat_field.glb")

var _plants: MeshInstance3D
var _mowers := FieldCrew.new()
var _pickers := FieldCrew.new()


## `turn` : le quart de tour du champ de la ferme. À placer au milieu du blé.
func setup(center: Vector2, turn: float, ground: Callable) -> void:
	var model: Node3D = FactionModels.create(MODEL)
	model.scale = Vector3.ONE * ModelScale.DEPOSIT
	model.rotation.y = -turn
	add_child(model)
	_plants = DepositNode.plants_of(model)
	_mowers.setup(0, Goods.FOOD, 0.0, center, turn, ground)
	_pickers.setup(0, Goods.SPICES, DepositNode.PICKERS_START, center, turn, ground)
	for crew: FieldCrew in [_mowers, _pickers]:
		crew.set_process(false)
		add_child(crew)


## Quatre faucheurs, puis un cueilleur de plus par niveau de la ferme.
func show_workers(faction: int, level: int, is_rest: bool, path: FarmPath) -> void:
	_mowers.show_crew(faction, LabourersNode.TEAM, is_rest, path)
	_pickers.show_crew(faction, level - 1, is_rest, path)


func crews() -> Array[FieldCrew]:
	return [_mowers, _pickers]


func _process(_delta: float) -> void:
	_plants.set_instance_shader_parameter(&"reaped", _mowers.reaped())
