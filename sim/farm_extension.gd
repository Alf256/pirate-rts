class_name FarmExtension
extends RefCounted
## Ce que le joueur ajoute à une exploitation bâtie, de 0 à cinq niveaux : une réserve à
## toutes, un moulin au champ de nourriture. `FarmExtensionSystem` les bâtit.

enum { NONE, MILL, RESERVE }

const NAMES: Dictionary[int, String] = {MILL: "Moulin", RESERVE: "Réserve"}
## Le nom de la réserve d'un champ de nourriture.
const GRANARY: String = "Grenier"


## `index` : rang de la scierie ou de la cabane de pêcheur, ou -1 pour un gisement.
static func title(extension: int, goods: int, index: int) -> String:
	if extension == RESERVE and goods == Goods.FOOD and index < 0:
		return GRANARY
	return NAMES[extension]


## Le moulin est au champ, pas à la cabane de pêcheur.
static func is_allowed(extension: int, goods: int, index: int) -> bool:
	return extension == RESERVE or extension == MILL and goods == Goods.FOOD and index < 0


## 0 tant qu'elle n'est pas bâtie.
static func level_of(port: Port, extension: int, goods: int, index: int) -> int:
	if extension == MILL:
		return port.mill_level if is_allowed(MILL, goods, index) else 0
	return port.reserve_levels.get(goods, 0) if index < 0 else port.building_reserves[index]
