class_name InkButton
extends Button
## Bouton écrit à l'encre sur le parchemin : au survol, un trait de plume se dessine
## dessous.

const DRAW_TIME: float = 0.28
const INK: Color = Color(0.45, 0.07, 0.04)
const POINTS: int = 28
const SWELL: float = 2.6

## Part du trait déjà dessinée.
var _drawn: float = 0.0
var _tween: Tween


func _ready() -> void:
	mouse_entered.connect(_underline.bind(1.0))
	mouse_exited.connect(_underline.bind(0.0))
	focus_entered.connect(_underline.bind(1.0))
	focus_exited.connect(_underline.bind(0.0))


func _draw() -> void:
	if _drawn <= 0.0 or disabled:
		return
	var text_width: float = get_theme_font(&"font").get_string_size(
		text, HORIZONTAL_ALIGNMENT_LEFT, -1, get_theme_font_size(&"font_size")
	).x
	var start := Vector2((size.x - text_width) / 2.0 - 8.0, size.y - 7.0)
	var length: float = text_width + 16.0
	var last: Vector2 = start
	for index: int in range(1, POINTS + 1):
		var share: float = float(index) / POINTS
		if share > _drawn:
			break
		var point: Vector2 = start + Vector2(length * share, sin(share * 5.2 + 0.4) * 1.8 - share * 1.5)
		# Le trait s'épaissit au milieu et finit en pointe.
		draw_line(last, point, INK, 0.7 + SWELL * sin(share * PI) * 0.7, true)
		last = point


func _underline(drawn: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_show_drawn, _drawn, drawn, DRAW_TIME)


func _show_drawn(drawn: float) -> void:
	_drawn = drawn
	queue_redraw()
