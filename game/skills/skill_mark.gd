class_name SkillMark
extends Control
## Au bout de la ligne d'une compétence : le cachet de ce qui est acquis, le prix à
## entourer, ou un cadenas.

enum State { LEARNED, AVAILABLE, TOO_DEAR, LOCKED }

const INK: Color = Color(0.23, 0.13, 0.07)
const RED: Color = Color(0.68, 0.12, 0.08)
const PAPER: Color = Color(0.87, 0.76, 0.57)
const RADIUS: float = 23.0
const FONT_SIZE: int = 18
const FONT: FontFile = preload("res://assets/fonts/im_fell_english.woff2")

var _state: State = State.LOCKED
var _price: String
var _seal: Texture2D


func show_state(state: State, price: String, seal: Texture2D) -> void:
	_state = state
	_price = price
	_seal = seal
	queue_redraw()


func _draw() -> void:
	var middle: Vector2 = size / 2.0
	match _state:
		State.LEARNED:
			draw_texture_rect(_seal, Rect2(Vector2(size.x / 2.0 - 30.0, middle.y - 30.0), Vector2(60, 60)), false)
		State.AVAILABLE:
			draw_arc(middle, RADIUS, 0.0, TAU, 48, RED, 2.6, true)
			_write(middle, RED)
		State.TOO_DEAR:
			draw_arc(middle, RADIUS, 0.0, TAU, 48, Color(INK, 0.4), 1.6, true)
			_write(middle, Color(INK, 0.6))
		State.LOCKED:
			_draw_lock(middle - Vector2(19, 0), Color(INK, 0.75))
			_write(middle + Vector2(17, 0), Color(INK, 0.75))


func _write(middle: Vector2, color: Color) -> void:
	var width: float = FONT.get_string_size(_price, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	draw_string(
		FONT, middle + Vector2(-width / 2.0, FONT_SIZE * 0.32), _price,
		HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color
	)


func _draw_lock(middle: Vector2, color: Color) -> void:
	draw_arc(middle + Vector2(0, -6), 7.0, PI, TAU, 20, color, 3.0, true)
	for side: float in [-7.0, 7.0]:
		draw_line(middle + Vector2(side, -6), middle + Vector2(side, 0), color, 3.0, true)
	draw_rect(Rect2(middle + Vector2(-11, -2), Vector2(22, 17)), color)
	draw_circle(middle + Vector2(0, 4), 2.4, PAPER)
	draw_line(middle + Vector2(0, 4), middle + Vector2(0, 10), PAPER, 2.0)
