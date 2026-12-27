class_name FactionLook
extends RefCounted
## Allure d'un camp là où il n'a pas encore ses propres modèles : il emprunte ceux d'un autre.

const STAND_INS: Dictionary[int, int] = {Faction.ISLANDER: Faction.PIRATE}


static func of(faction: int) -> int:
	return STAND_INS.get(faction, faction)
