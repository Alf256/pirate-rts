class_name WindRose
extends Control
## Rose des vents, dans le coin de la minimap et tournée comme elle : sa flèche montre où
## le vent pousse, et le nombre les secondes avant qu'il tourne.

const FACE_COLOR: Color = Color(0.13, 0.08, 0.05, 0.82)
const RIM_COLOR: Color = Color("c79a4b")
const ARROW_COLOR: Color = Color("f7ecd0")
const TURNING_COLOR: Color = Color("ffb52e")
## Le nord se distingue des trois autres pointes.
const NORTH_COLOR: Color = Color("ff6b4a")
const HELP: String = (
	"Le vent pousse les navires dans le sens de la flèche.\n"
	+ "Dans ce sens : %d %% plus vite. En face : %d %% plus lent.\n"
	+ "Il tourne dans %d s."
)

var _wind: Wind
var _is_turning: bool = false
## De la carte vers le plan de l'écran.
var _on_screen: Transform2D = MatchCamera.screen_at(0.0)

@onready var _time: Label = %WindTime


func show_view(view: PlayerView) -> void:
	_is_turning = _wind != null and absf(angle_difference(_wind.heading, view.wind.heading)) > 0.001
	_wind = view.wind
	var seconds: int = ceili(_wind.time_left)
	_time.text = "%d s" % seconds
	var share: int = roundi(view.balance().wind_effect * 100.0)
	tooltip_text = HELP % [share, share, seconds]
	queue_redraw()


## La caméra a tourné.
func show_turn(on_screen: Transform2D) -> void:
	_on_screen = on_screen
	queue_redraw()


## Sens du nord à l'écran.
func north() -> Vector2:
	return (_on_screen * Vector2.UP).normalized()


## Sens de la flèche à l'écran, où la caméra regarde la carte de biais.
func arrow() -> Vector2:
	return (_on_screen * _wind.way()).normalized()


func _draw() -> void:
	var radius: float = size.x / 2.0 - 2.0
	var middle := Vector2.ONE * size.x / 2.0
	draw_circle(middle, radius, FACE_COLOR)
	draw_arc(middle, radius, 0.0, TAU, 40, RIM_COLOR, 2.0, true)
	for quarter: int in 4:
		var out: Vector2 = (
			_on_screen * Vector2.from_angle(quarter * PI / 2.0)
		).normalized()
		draw_line(middle + out * radius * 0.72, middle + out * radius, RIM_COLOR, 2.0, true)
	draw_line(middle + north() * radius * 0.62, middle + north() * radius, NORTH_COLOR, 4.0, true)
	if _wind == null:
		return
	var way: Vector2 = arrow()
	var side: Vector2 = way.orthogonal()
	var color: Color = TURNING_COLOR if _is_turning else ARROW_COLOR
	draw_line(middle - way * radius * 0.68, middle + way * radius * 0.2, color, 4.0, true)
	draw_colored_polygon(PackedVector2Array([
		middle + way * radius * 0.82, middle + way * radius * 0.05 + side * radius * 0.42,
		middle + way * radius * 0.05 - side * radius * 0.42,
	]), color)
