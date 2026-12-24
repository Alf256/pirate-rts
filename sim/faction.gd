class_name Faction
extends RefCounted

enum { ENGLISH, FRENCH, SPANISH, PIRATE }


static func is_merchant(faction: int) -> bool:
	return faction != PIRATE
