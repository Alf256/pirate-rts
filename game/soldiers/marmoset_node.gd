class_name MarmosetNode
extends Node3D
## Un ouistiti loin de son dresseur. Ses gestes sont dans son modèle.

const MODEL: PackedScene = preload("res://assets/models/islander_marmoset.glb")
const RUN: StringName = &"run-loop"
const IDLE: StringName = &"idle-loop"
const GRAB: StringName = &"grab"
## Plus gros que sur l'épaule du dresseur : le port volé doit pouvoir le voir.
const SIZE: float = 0.75
const BLEND: float = 0.15
## Part de l'écart avec l'hôte rattrapée en une seconde.
const CATCH_UP: float = 5.0
const TURN_SPEED: float = 6.0
## Écart en dessous duquel il est à l'arrêt.
const STILL: float = 0.02

var _target: Vector3
var _facing: float = 0.0
var _is_grabbing: bool = false
var _player: AnimationPlayer
var _loot: Node3D


static func create() -> MarmosetNode:
	var node := MarmosetNode.new()
	var model: Node3D = FactionModels.create(MODEL)
	model.scale *= ModelScale.SOLDIER * SIZE
	node.add_child(model)
	node._player = model.find_child("AnimationPlayer", true, false)
	node._loot = model.find_child("loot", true, false)
	node._loot.hide()
	return node


func show_marmoset(marmoset: Marmoset, place: Vector3) -> void:
	_target = place
	_is_grabbing = marmoset.is_grabbing
	_loot.visible = marmoset.is_loaded


func gesture() -> StringName:
	return StringName(_player.assigned_animation)


func _process(delta: float) -> void:
	var gap: Vector3 = _target - position
	position += gap * minf(CATCH_UP * delta, 1.0)
	var direction := Vector2(gap.x, gap.z)
	var is_running: bool = direction.length() > STILL
	if is_running:
		_facing = MapSpace.to_yaw(direction.angle())
	rotation.y = lerp_angle(rotation.y, _facing, minf(TURN_SPEED * delta, 1.0))
	_play(RUN if is_running else GRAB if _is_grabbing else IDLE)


func _play(gesture_name: StringName) -> void:
	# Godot retire « -loop » du nom des gestes qu'il répète.
	var found := StringName(gesture_name.trim_suffix("-loop"))
	if not _player.has_animation(found):
		found = gesture_name
	if _player.assigned_animation != found or not _player.is_playing():
		_player.play(found, BLEND)
