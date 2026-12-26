class_name NightSign
extends Control
## Lune au-dessus de la rose des vents, du crépuscule à l'aurore : elle rappelle que tous
## voient moins loin, et de combien.

const FACE_COLOR: Color = Color(0.05, 0.08, 0.17, 0.88)
const RIM_COLOR: Color = Color("c79a4b")
const MOON_COLOR: Color = Color("f7ecd0")
const HELP: String = (
	"La nuit, vos navires, vos ports et vos soldats voient moins loin.\n"
	+ "Vos adversaires aussi. Plein jour dans %d s."
)

@onready var _share: Label = %VisionShare


func show_view(view: PlayerView) -> void:
	visible = DayCycle.night_share(view.balance(), view.time) > 0.0
	if visible:
		_share.text = "vue %d %%" % roundi(
			DayCycle.vision_share(view.balance(), view.time) * 100.0
		)
		tooltip_text = HELP % ceili(DayCycle.time_to_day(view.balance(), view.time))


## Un croissant : la lune, mordue par un disque de la couleur du fond.
func _draw() -> void:
	var middle := Vector2.ONE * size.x / 2.0
	var radius: float = size.x / 2.0 - 2.0
	draw_circle(middle, radius, FACE_COLOR)
	draw_arc(middle, radius, 0.0, TAU, 40, RIM_COLOR, 2.0, true)
	draw_circle(middle, radius * 0.6, MOON_COLOR)
	draw_circle(middle + Vector2(radius * 0.32, -radius * 0.16), radius * 0.52, Color(FACE_COLOR, 1.0))
