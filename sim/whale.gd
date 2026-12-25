class_name Whale
extends RefCounted
## Baleine au large. Elle respire en surface, puis plonge et disparaît un moment. Un
## baleinier à portée la harponne : elle fuit jusqu'à être prise ou lâchée.

## Négatif, pour ne jamais se confondre avec celui d'un navire dans un ordre.
var id: int
var position: Vector2
var heading: float = 0.0
## Sous l'eau : seul celui qui la chasse devine encore son ombre.
var is_under: bool = false
## Navire qui la harponne, ou 0, et avancement de la prise, de 0 à 1.
var hunter_id: int = 0
var progress: float = 0.0
## Vrai si le joueur n'aperçoit que son souffle, au-delà de sa portée de vue.
var is_far: bool = false

# Reste chez l'hôte :
## Avant de plonger ou de remonter, en secondes.
var phase_left: float = 0.0
## Secondes passées hors de portée de son chasseur.
var time_loose: float = 0.0
## Là où elle tourne en rond quand rien ne la presse.
var home: Vector2


## De loin, on ne sait que l'endroit du souffle.
func to_dict(in_sight: bool) -> Dictionary:
	var data: Dictionary = {"id": id, "position": position}
	if in_sight:
		data["heading"] = heading
		data["is_under"] = is_under
		data["hunter_id"] = hunter_id
		data["progress"] = progress
	return data


static func from_dict(data: Dictionary) -> Whale:
	var whale := Whale.new()
	whale.id = data["id"]
	whale.position = data["position"]
	whale.is_far = not data.has("heading")
	whale.heading = data.get("heading", 0.0)
	whale.is_under = data.get("is_under", false)
	whale.hunter_id = data.get("hunter_id", 0)
	whale.progress = data.get("progress", 0.0)
	return whale
