class_name Traveller
extends Node3D
## Voyageur qui apporte une quête : il débarque au bout du quai, son sac à la main, et
## attend au pied du port. Une fois la réponse donnée, il repart par où il est venu.

## Bout et pied du quai, en unités du modèle de port : les mêmes pour tous les camps.
const QUAY_END: Vector3 = Vector3(8.1, 1.26, -0.95)
const QUAY_FOOT: Vector3 = Vector3(4.3, 1.26, -0.95)
const FIGURE: StringName = &"merchant"
## Unités de carte par seconde.
const PACE: float = 0.8

var _figure: MeshInstance3D
var _is_leaving: bool = false
var _stroller: Stroller
## Où il devrait être ; `_stroller` l'y mène en douceur.
var _place: Vector3 = QUAY_END


func _init(faction: int) -> void:
	var residents: Node3D = FactionModels.create(FactionModels.RESIDENTS[faction])
	_figure = residents.find_child(FIGURE, true, false).duplicate()
	residents.free()
	_figure.scale = Vector3.ONE * ModelScale.TOWNSFOLK / ModelScale.PORT
	_figure.position = QUAY_END
	add_child(_figure)
	_stroller = Stroller.new(_figure, ModelScale.PORT)


func leave() -> void:
	_is_leaving = true


func _process(delta: float) -> void:
	var goal: Vector3 = QUAY_END if _is_leaving else QUAY_FOOT
	var step: float = PACE * delta / ModelScale.PORT
	_place = _place.move_toward(goal, step)
	if _is_leaving and _stroller.is_at(goal):
		queue_free()
	# Il regarde où il va, puis vers le port.
	_stroller.go(_place, 0.0 if _is_leaving else PI, delta)
	_figure.set_instance_shader_parameter(&"carry", 1.0)
