class_name FarmExtension
extends RefCounted
## Ce que le joueur ajoute à une exploitation bâtie, de 0 à cinq niveaux : une réserve à
## toutes, un moulin au champ de nourriture, une indigoterie à la carrière des Français. `FarmExtensionSystem` les bâtit.

enum { NONE, MILL, RESERVE, INDIGO_WORKS }

const NAMES: Dictionary[int, String] = {
	MILL: "Moulin", RESERVE: "Réserve", INDIGO_WORKS: "Indigoterie",
}
## Le nom de la réserve d'un champ de nourriture.
const GRANARY: String = "Grenier"


## `index` : rang de la scierie ou de la cabane de pêcheur, ou -1 pour un gisement.
static func title(extension: int, goods: int, index: int) -> String:
	if extension == RESERVE and goods == Goods.FOOD and index < 0:
		return GRANARY
	return NAMES[extension]


## Le moulin est au champ, pas à la cabane de pêcheur. L'indigoterie est à la carrière.
static func is_allowed(extension: int, goods: int, index: int) -> bool:
	match extension:
		MILL:
			return goods == Goods.FOOD and index < 0
		INDIGO_WORKS:
			return goods == Goods.STONE and index < 0
	return true


## Ce camp sait-il la bâtir ? Prise avec son port, elle sert à n'importe qui.
static func is_known_by(faction: int, extension: int) -> bool:
	return extension != INDIGO_WORKS or Goods.can_obtain(faction, Goods.INDIGO)


## Ce qui agrandit la cour de ce gisement : un moulin, une indigoterie, ou rien.
static func in_yard(goods: int) -> int:
	return {Goods.FOOD: MILL, Goods.STONE: INDIGO_WORKS}.get(goods, NONE)


## 0 tant qu'elle n'est pas bâtie.
static func level_of(port: Port, extension: int, goods: int, index: int) -> int:
	if extension == NONE:
		return 0
	if extension == MILL:
		return port.mill_level if is_allowed(MILL, goods, index) else 0
	if extension == INDIGO_WORKS:
		return port.indigo_level if is_allowed(INDIGO_WORKS, goods, index) else 0
	return port.reserve_levels.get(goods, 0) if index < 0 else port.building_reserves[index]
