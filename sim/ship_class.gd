class_name ShipClass
extends RefCounted
## Classe d'un navire. Un port ne construit que le petit navire ; assez expérimenté, il
## devient, pour toujours, un des quatre gros. Une cabane de pêcheur arme la barque de pêche. Le type
## du navire, lui, donne son temps d'abordage.

## `NONE` : le navire amiral, qui garde les valeurs de son type.
enum { NONE, SMALL, FRIGATE, GALLEON, SHIP_OF_THE_LINE, WHALER, FISHING_BOAT }

const CHOICES: Array[int] = [FRIGATE, GALLEON, SHIP_OF_THE_LINE, WHALER]
const NAMES: Dictionary[int, String] = {
	FRIGATE: "Frégate",
	GALLEON: "Galion",
	SHIP_OF_THE_LINE: "Vaisseau de ligne",
	WHALER: "Baleinier",
	FISHING_BOAT: "Barque de pêche",
}
## Petit navire de chaque type.
const SMALL_NAMES: Dictionary[int, String] = {
	ShipType.FRIGATE: "Goélette",
	ShipType.GALLEON: "Patache",
	ShipType.BRIG: "Chébec",
	ShipType.PIROGUE: "Pirogue à balancier",
}


static func name_of(ship: Ship) -> String:
	match ship.ship_class:
		NONE:
			return ShipType.NAMES[ship.type]
		SMALL:
			return SMALL_NAMES[ship.type]
		FISHING_BOAT when ship.type == ShipType.PIROGUE:
			return "Pirogue de pêche"
	return NAMES[ship.ship_class]


static func is_big(ship_class: int) -> bool:
	return ship_class in CHOICES
