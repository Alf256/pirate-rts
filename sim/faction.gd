class_name Faction
extends RefCounted

enum { ENGLISH, FRENCH, SPANISH, PIRATE, ISLANDER }


## Vrai s'il commerce avec l'Europe.
static func is_merchant(faction: int) -> bool:
	return faction not in [PIRATE, ISLANDER]
