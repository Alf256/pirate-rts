class_name ShipUpgrade
## Améliorations d'un navire : une à chaque niveau gagné, gratuite et prise en mer. On peut
## reprendre la même, et elles s'ajoutent aux modules. Leurs effets sont dans `Balance`.

enum { HOLD, WINDWARD, HARPOON, RAPID_FIRE, GENEROUS_POWDER, BALLISTICS }

const WHALER: Array[int] = [HOLD, WINDWARD, HARPOON]
## Une pirogue n'a pas de canon à améliorer.
const PIROGUE: Array[int] = [HOLD, WINDWARD]
const COMBAT: Array[int] = [RAPID_FIRE, GENEROUS_POWDER, BALLISTICS]
const NAMES: Dictionary[int, String] = {
	HOLD: "Grande cale", WINDWARD: "À contre-vent", HARPOON: "Tuer Willy",
	RAPID_FIRE: "Tir rapide", GENEROUS_POWDER: "Poudre généreuse", BALLISTICS: "Balistique",
}


## Celles que ce navire peut prendre.
static func choices(ship: Ship) -> Array[int]:
	if ship.is_pirogue():
		return PIROGUE
	return WHALER if ship.ship_class == ShipClass.WHALER else COMBAT


## Choix que ce navire peut encore faire. Un petit navire devenu baleinier garde les siennes.
static func open_count(ship: Ship) -> int:
	return maxi(ship.level - 1 - ship.upgrades.size(), 0)
