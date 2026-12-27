class_name Whale
extends RefCounted
## Baleine au large. Elle respire en surface, puis plonge et disparaît un moment. Un
## baleinier lâche ses baleinières sur elle : elle est prise, ou s'enfuit.

## Négatif, pour ne jamais se confondre avec celui d'un navire dans un ordre.
var id: int
var position: Vector2
var heading: float = 0.0
## Un `WhaleBreed`.
var breed: int = WhaleBreed.HUMPBACK
## De 1 à 5 : il monte quand elle échappe à des baleinières.
var level: int = 1
## Sous l'eau : seul celui qui la traque devine encore son ombre.
var is_under: bool = false
## Navire dont les baleinières rament vers elle, ou 0, leur nombre, et la part du chemin
## qu'elles ont faite, de 0 à 1.
var hunter_id: int = 0
var boats: int = 0
var progress: float = 0.0
## Vrai si le joueur n'aperçoit que son souffle, au-delà de sa portée de vue.
var is_far: bool = false

# Reste chez l'hôte :
## Avant de plonger ou de remonter, en secondes.
var phase_left: float = 0.0
## Chance d'être harponnée, fixée quand les baleinières sont parties.
var chance: float = 0.0
## Là où elle tourne en rond quand rien ne la presse.
var home: Vector2
## Son banc, et sa place par rapport à lui. Aucun pour une baleine qui s'est enfuie,
## tant qu'elle n'a pas reparu.
var pod: WhalePod
var slot: Vector2
## Lâchers de baleinières auxquels elle a échappé.
var escapes: int = 0
## Avant de pouvoir heurter un autre navire, en secondes.
var ram_wait: float = 0.0
## Dégâts reçus au canon. Ils restent quand elle plonge.
var wounds: float = 0.0
## Avant de reparaître au large, en secondes, une fois qu'elle a fui.
var away_left: float = 0.0


## De loin, on ne sait que l'endroit du souffle.
func to_dict(in_sight: bool) -> Dictionary:
	var data: Dictionary = {"id": id, "position": position}
	if in_sight:
		data["heading"] = heading
		data["breed"] = breed
		data["level"] = level
		data["is_under"] = is_under
		data["hunter_id"] = hunter_id
		data["boats"] = boats
		data["progress"] = progress
	return data


static func from_dict(data: Dictionary) -> Whale:
	var whale := Whale.new()
	whale.id = data["id"]
	whale.position = data["position"]
	whale.is_far = not data.has("heading")
	whale.heading = data.get("heading", 0.0)
	whale.breed = data.get("breed", WhaleBreed.HUMPBACK)
	whale.level = data.get("level", 1)
	whale.is_under = data.get("is_under", false)
	whale.hunter_id = data.get("hunter_id", 0)
	whale.boats = data.get("boats", 0)
	whale.progress = data.get("progress", 0.0)
	return whale
