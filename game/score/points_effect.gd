class_name PointsEffect
extends Label3D
## Les points gagnés, qui s'élèvent là où ils l'ont été.

const DURATION: float = 2.5
const START_HEIGHT: float = 12.0
const RISE: float = 8.0


static func create(map_position: Vector2, points: int, reason: String = "") -> PointsEffect:
	var effect := PointsEffect.new()
	effect.text = ("%s +%d" % [reason, points] if points > 0 else reason).strip_edges()
	effect.position = MapSpace.to_scene(map_position) + Vector3.UP * START_HEIGHT
	return effect


func _ready() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	pixel_size = 0.06
	font_size = 64
	outline_size = 16
	modulate = Color(1.0, 0.86, 0.4)
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(self, "position:y", START_HEIGHT + RISE, DURATION)
	tween.tween_property(self, "modulate:a", 0.0, DURATION).set_ease(Tween.EASE_IN)
	tween.tween_property(self, "outline_modulate:a", 0.0, DURATION).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(queue_free)
