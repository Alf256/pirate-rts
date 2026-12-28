class_name LoneSoldier
extends Node3D
## Une unité d'un seul homme, guerrier perroquet ou dresseur de ouistitis : ses gestes sont dans
## son modèle. Il marche, monte la garde, frappe ou envoie un ouistiti, et tombe quand il est
## vaincu.

const MODELS: Dictionary[int, PackedScene] = {
	SoldiersWeapon.WAR_CLUB: preload("res://assets/models/islander_parrot_warrior.glb"),
	SoldiersWeapon.MARMOSETS: preload("res://assets/models/islander_marmoset_trainer.glb"),
}
## Ce qu'il fait de son bras, d'après ce qu'il porte.
const ACTIONS: Dictionary[int, StringName] = {
	SoldiersWeapon.WAR_CLUB: &"attack", SoldiersWeapon.MARMOSETS: &"send",
}
const IDLE: StringName = &"idle"
const WALK: StringName = &"walk"
## Un peu plus grand qu'un soldat : il est seul, on doit le voir.
const SIZE: float = 0.62
## Un geste passe à l'autre en douceur, en secondes.
const BLEND: float = 0.18

## Secondes depuis sa chute, ou -1 s'il est debout.
var _fallen: float = -1.0
var _player: AnimationPlayer
var _action: StringName
## Le ouistiti sur l'épaule d'un dresseur, ou null.
var _pet: Node3D
var _marmosets: int = 0


static func create(weapon: int) -> LoneSoldier:
	var soldier := LoneSoldier.new()
	var model: Node3D = FactionModels.create(MODELS[weapon])
	soldier._action = ACTIONS[weapon]
	soldier._pet = model.find_child("pet", true, false)
	model.scale *= SIZE
	soldier.add_child(model)
	soldier._player = model.find_child("AnimationPlayer", true, false)
	soldier._play(IDLE)
	return soldier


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
		_play(_action)


## Un de moins : il vient de l'envoyer.
func show_marmosets(count: int) -> void:
	if _pet == null:
		return
	if count < _marmosets:
		strike()
	_marmosets = count
	_pet.visible = count > 0


func advance(delta: float, is_walking: bool) -> void:
	if not is_standing():
		_fallen += delta
		visible = _fallen < SoldiersNode.SUNK
		_lie()
	elif is_walking:
		_play(WALK)
	elif gesture() != _action or not _player.is_playing():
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
