class_name ViewClock
extends RefCounted
## Heure de partie à afficher. Elle suit les vues reçues avec un léger retard :
## une vue en retard ou perdue ne fige pas les navires.

const DELAY: float = 0.1
## Écart au-delà duquel on saute au lieu de rattraper en douceur.
const MAX_DRIFT: float = 0.5

var now: float = 0.0

var _latest: float = 0.0
var _started: bool = false


func receive(view_time: float) -> void:
	_latest = maxf(_latest, view_time)
	if not _started:
		_started = true
		now = _latest - DELAY


func advance(delta: float) -> void:
	if not _started:
		return
	now += delta
	var drift: float = _latest - DELAY - now
	now += drift if absf(drift) > MAX_DRIFT else drift * minf(delta, 1.0)
