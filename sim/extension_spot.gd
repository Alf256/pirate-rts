class_name ExtensionSpot
extends RefCounted
## Où le joueur a posé une extension d'une de ses exploitations.

## Une valeur de `FarmExtension`.
var extension: int = FarmExtension.NONE
## Le gisement, la scierie ou la cabane de pêcheur qu'elle sert.
var home: Vector2
var place: Vector2
## Crans choisis par le joueur.
var turn: int = 0


static func create(
	p_extension: int, p_home: Vector2, p_place: Vector2, p_turn: int = 0
) -> ExtensionSpot:
	var spot := ExtensionSpot.new()
	spot.extension = p_extension
	spot.home = p_home
	spot.place = p_place
	spot.turn = p_turn
	return spot


func is_at(p_home: Vector2) -> bool:
	return home.is_equal_approx(p_home)


## Ce qu'elle occupe, du milieu à son bord.
func radius() -> float:
	return FarmDomain.RADII[extension]


## Le même pour un ordre : le point, puis les crans.
func to_text() -> String:
	return "%.3f %.3f %d" % [place.x, place.y, turn]


## Rend null si ce texte, écrit par un client, n'est pas une place.
static func from_text(text: String, p_extension: int, p_home: Vector2) -> ExtensionSpot:
	var parts: PackedStringArray = text.split(" ")
	if parts.size() != 3 or not (
		parts[0].is_valid_float() and parts[1].is_valid_float() and parts[2].is_valid_int()
	):
		return null
	var point := Vector2(parts[0].to_float(), parts[1].to_float())
	if not point.is_finite():
		return null
	return create(p_extension, p_home, point, posmod(parts[2].to_int(), Building.TURNS))


func to_dict() -> Dictionary:
	return {"extension": extension, "home": home, "place": place, "turn": turn}


static func from_dict(data: Dictionary) -> ExtensionSpot:
	return create(data["extension"], data["home"], data["place"], data["turn"])
