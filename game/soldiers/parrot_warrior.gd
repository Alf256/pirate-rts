class_name ParrotWarrior
extends Node3D
## Le guerrier perroquet : ses gestes sont dans son modèle. Il marche, monte la garde, abat sa
## massue, et tombe quand il est vaincu.

const MODEL: PackedScene = preload("res://assets/models/islander_parrot_warrior.glb")
const IDLE: StringName = &"idle"
const WALK: StringName = &"walk"
const ATTACK: StringName = &"attack"
## Un peu plus grand qu'un soldat : il est seul, on doit le voir.
const SIZE: float = 0.62
## Un geste passe à l'autre en douceur, en secondes.
const BLEND: float = 0.18

## Secondes depuis sa chute, ou -1 s'il est debout.
var _fallen: float = -1.0
var _player: AnimationPlayer


static func create() -> ParrotWarrior:
	var warrior := ParrotWarrior.new()
	var model: Node3D = FactionModels.create(MODEL)
	model.scale *= SIZE
	warrior.add_child(model)
	warrior._player = model.find_child("AnimationPlayer", true, false)
	warrior._play(IDLE)
	return warrior


func is_standing() -> bool:
	return _fallen < 0.0


func gesture() -> StringName:
	return StringName(_player.assigned_animation.trim_suffix("-loop"))


## `at_once` : le corps est déjà enterré, personne ne tombe sous nos yeux.
func show_standing(should_stand: bool, at_once: bool = false) -> void:
	if should_stand == is_standing():
		return
	_fallen = -1.0 if should_stand else SoldiersNode.SUNK if at_once else 0.0
	visible = should_stand or not at_once
	_player.active = should_stand
	_lie()


func strike() -> void:
	if is_standing():
		_player.stop()
		_play(ATTACK)


func advance(delta: float, is_walking: bool) -> void:
	if not is_standing():
		_fallen += delta
		visible = _fallen < SoldiersNode.SUNK
		_lie()
	elif is_walking:
		_play(WALK)
	elif gesture() != ATTACK or not _player.is_playing():
		_play(IDLE)


## Il bascule en arrière, reste à terre, puis s'enfonce.
func _lie() -> void:
	var share: float = clampf(_fallen / SoldiersNode.FALLING, 0.0, 1.0)
	rotation.z = share * share * PI / 2.0
	position.y = -SoldiersNode.GRAVE_DEPTH / ModelScale.SOLDIER * clampf(
		inverse_lerp(SoldiersNode.SINKING, SoldiersNode.SUNK, _fallen), 0.0, 1.0
	)


func _play(gesture_name: StringName) -> void:
	var looped := StringName(gesture_name + "-loop")
	var found: StringName = looped if _player.has_animation(looped) else gesture_name
	if _player.assigned_animation != found or not _player.is_playing():
		_player.play(found, BLEND)
