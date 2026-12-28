class_name Traveller
extends Node3D
## Voyageur qui apporte une quête : il débarque au bout du quai, son sac à la main, et
## attend au pied du port. Une fois la réponse donnée, il repart par où il est venu. Dans un village
## indigène, c'est un ouistiti.

## Bout et pied du quai, en unités du modèle de port : les mêmes pour tous les camps.
const QUAY_END: Vector3 = Vector3(8.1, 1.26, -0.95)
const QUAY_FOOT: Vector3 = Vector3(4.3, 1.26, -0.95)
## Du quai au ponton d'un village, plus bas et au milieu.
const TO_PIER: Vector3 = Vector3(0.0, -0.34, 0.95)
const FIGURE: StringName = &"merchant"
## Unités de carte par seconde.
const PACE: float = 0.8

var _figure: MeshInstance3D
var _offset: Vector3 = Vector3.ZERO
var _is_leaving: bool = false
var _walked: float = 0.0


func _init(faction: int) -> void:
	var is_marmoset: bool = faction == Faction.ISLANDER
	if is_marmoset:
		_offset = TO_PIER
	var people: Node3D = FactionModels.create(
		FactionModels.LABOURERS[faction] if is_marmoset else FactionModels.RESIDENTS[faction]
	)
	_figure = people.find_child("labourer_0" if is_marmoset else String(FIGURE), true, false).duplicate()
	people.free()
	_figure.scale = Vector3.ONE * ModelScale.TOWNSFOLK / ModelScale.PORT
	_figure.position = QUAY_END + _offset
	add_child(_figure)


func leave() -> void:
	_is_leaving = true


func _process(delta: float) -> void:
	var goal: Vector3 = _offset + (QUAY_END if _is_leaving else QUAY_FOOT)
	var step: float = PACE * delta / ModelScale.PORT
	var is_walking: bool = not _figure.position.is_equal_approx(goal)
	if is_walking:
		_walked += minf(step, _figure.position.distance_to(goal))
		_figure.position = _figure.position.move_toward(goal, step)
	elif _is_leaving:
		queue_free()
	# Il regarde où il va, puis vers le port.
	_figure.rotation.y = 0.0 if _is_leaving else PI
	_figure.set_instance_shader_parameter(&"walk", float(is_walking))
	_figure.set_instance_shader_parameter(&"carry", 1.0)
	_figure.set_instance_shader_parameter(&"phase", _walked * ModelScale.PORT * TownLife.STRIDE)
