class_name Launching
extends RefCounted
## Mise à l'eau d'un navire neuf, de sa cale à sa place devant le port. Tous ceux qui voient
## le navire la voient.

## Part du temps où il attend que les cales sautent, et où il finit d'entrer dans l'eau.
const RELEASED: float = 0.12
const AFLOAT: float = 0.5

var from: Vector2
## Il sort droit devant, puis tourne vers sa place.
var through: Vector2
var to: Vector2
var heading: float
var height: float
## Part du temps écoulée, de 0 à 1.
var share: float = 0.0


func place() -> Vector2:
	var way: float = smoothstep(RELEASED, 1.0, share)
	return from.lerp(through, way).lerp(through.lerp(to, way), way)


## Cap le long du trajet.
func course() -> float:
	var way: float = smoothstep(RELEASED, 1.0, share)
	var ahead: Vector2 = (through - from).lerp(to - through, way)
	return ahead.angle() if ahead.length() > 0.1 else heading


func to_dict() -> Dictionary:
	return {"from": from, "heading": heading, "height": height, "share": share}


## Le client reçoit déjà la place du navire : il n'a pas besoin du trajet.
static func from_dict(data: Dictionary) -> Launching:
	var launching := Launching.new()
	launching.from = data["from"]
	launching.heading = data["heading"]
	launching.height = data["height"]
	launching.share = data["share"]
	return launching
