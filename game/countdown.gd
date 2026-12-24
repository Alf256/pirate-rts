class_name Countdown
extends RefCounted


## Temps restant sous la forme 3:05.
static func text(time_left: float) -> String:
	var seconds: int = ceili(maxf(time_left, 0.0))
	return "%d:%02d" % [seconds / 60, seconds % 60]
