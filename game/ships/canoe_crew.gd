class_name CanoeCrew
extends Node
## Les gens d'une pirogue, déjà sculptés dans son modèle avec leurs gestes : ceux d'une pirogue à
## balancier pagaient en route, le pêcheur hale tant que le filet est à l'eau.

const REST: StringName = &"idle-loop"
const PADDLE: StringName = &"paddle-loop"
const HAUL: StringName = &"haul-loop"
## Un geste passe à l'autre en douceur, en secondes.
const BLEND: float = 0.35

var _player: AnimationPlayer


static func board(model: Node3D) -> CanoeCrew:
	var crew := CanoeCrew.new()
	crew.name = "CanoeCrew"
	crew._player = model.find_child("AnimationPlayer", true, false)
	model.add_child(crew)
	crew.show_busy(false)
	# Deux pirogues ne pagaient pas ensemble.
	crew._player.seek(randf() * crew._player.current_animation_length, true)
	return crew


## Vrai : ils pagaient, ou halent le filet.
func show_busy(is_busy: bool) -> void:
	var gesture: StringName = REST
	if is_busy:
		gesture = PADDLE if _has(PADDLE) else HAUL
	if _player.assigned_animation != _named(gesture):
		_player.play(_named(gesture), BLEND)


func is_fishing() -> bool:
	return _has(HAUL)


func is_busy() -> bool:
	return _player.assigned_animation != _named(REST)


func _has(gesture: StringName) -> bool:
	return _player.has_animation(_named(gesture))


## Godot retire « -loop » du nom d'un geste importé, et le fait tourner en boucle.
func _named(gesture: StringName) -> StringName:
	return gesture if _player.has_animation(gesture) else StringName(gesture.trim_suffix("-loop"))
