class_name WhalerUpgrade
## Améliorations d'un baleinier : une à chaque niveau gagné, gratuite et prise en mer. On
## peut reprendre la même, et elles s'ajoutent aux modules. Leurs effets sont dans `Balance`.

enum { HOLD, WINDWARD, HARPOON }

const ALL: Array[int] = [HOLD, WINDWARD, HARPOON]
const NAMES: Dictionary[int, String] = {
	HOLD: "Grande cale", WINDWARD: "À contre-vent", HARPOON: "Tuer Willy",
}


## Choix que ce navire peut encore faire.
static func open_count(ship: Ship) -> int:
	if ship.ship_class != ShipClass.WHALER:
		return 0
	return maxi(ship.level - 1 - ship.upgrades.size(), 0)
