class_name FarmExtension
extends RefCounted
## Ce que le joueur ajoute à une exploitation bâtie, de 0 à cinq niveaux : une réserve à
## toutes, une scie à eau et une pépinière à la scierie, sauf chez les Français. Chez eux, un moulin et une
## boulangerie au champ, une indigoterie à la carrière, une école des mousses à la cabane de
## pêcheur, une charpenterie fine à la scierie et des coureurs des bois au camp de trappeurs.
## `FarmExtensionSystem` les bâtit.

enum { NONE, MILL, RESERVE, INDIGO_WORKS, WATER_SAW, NURSERY, BAKERY, SCHOOL, CARPENTRY, RUNNERS }

const NAMES: Dictionary[int, String] = {
	MILL: "Moulin", BAKERY: "Boulangerie", RESERVE: "Réserve", INDIGO_WORKS: "Indigoterie",
	WATER_SAW: "Scie à eau", NURSERY: "Pépinière", SCHOOL: "École des mousses",
	CARPENTRY: "Charpenterie fine", RUNNERS: "Coureurs des bois",
}
## Extensions qu'une compétence débloque, et son nom. Prises avec leur port, elles servent à n'importe
## qui.
const UNLOCKED: Dictionary[int, StringName] = {
	SCHOOL: &"school", INDIGO_WORKS: &"indigo_works",
}
## Le nom de la réserve d'un champ de nourriture.
const GRANARY: String = "Grenier"


## `index` : rang de la scierie ou de la cabane de pêcheur, ou -1 pour un gisement.
static func title(extension: int, goods: int, index: int) -> String:
	if extension == RESERVE and goods == Goods.FOOD and index < 0:
		return GRANARY
	return NAMES[extension]


## Le moulin et la boulangerie sont au champ, pas à la cabane de pêcheur. L'indigoterie est à la carrière.
static func is_allowed(extension: int, goods: int, index: int) -> bool:
	match extension:
		MILL, BAKERY:
			return goods == Goods.FOOD and index < 0
		INDIGO_WORKS:
			return goods == Goods.STONE and index < 0
		WATER_SAW, NURSERY:
			return goods == Goods.WOOD
		SCHOOL:
			return goods == Goods.FOOD and index >= 0
		CARPENTRY:
			return goods == Goods.WOOD and index >= 0
		RUNNERS:
			return goods == Goods.FURS
	return true


## Ce camp sait-il la bâtir ? Prise avec son port, elle sert à n'importe qui. Les Indigènes n'en
## bâtissent aucune.
static func is_known_by(faction: int, extension: int) -> bool:
	if faction == Faction.ISLANDER:
		return false
	# Les Français n'ont ni scie à eau ni pépinière : leur scierie a la charpenterie fine.
	if extension in [WATER_SAW, NURSERY]:
		return faction != Faction.FRENCH
	if extension in [MILL, BAKERY, SCHOOL, CARPENTRY, RUNNERS]:
		return faction == Faction.FRENCH
	return extension != INDIGO_WORKS or Goods.can_obtain(faction, Goods.INDIGO)


static func is_unlocked(balance: Balance, player_id: int, extension: int) -> bool:
	return (
		not UNLOCKED.has(extension) or balance.skill_bonus(player_id, UNLOCKED[extension]) > 0
	)


## Une boulangerie demande la farine d'un moulin, déjà bâti dans ce champ.
static func is_ready_for(port: Port, extension: int, goods: int, index: int) -> bool:
	return extension != BAKERY or level_of(port, MILL, goods, index) > 0


## Ce qui agrandit la cour de ce gisement : un moulin, une indigoterie, ou rien.
static func in_yard(goods: int) -> int:
	return {Goods.FOOD: MILL, Goods.STONE: INDIGO_WORKS}.get(goods, NONE)


## L'extension propre à ce gisement, à côté de sa maison : la même, ou les coureurs des bois d'un
## camp de trappeurs, à qui la carte ne garde pas de place.
static func beside_house(goods: int) -> int:
	return RUNNERS if goods == Goods.FURS else in_yard(goods)


## 0 tant qu'elle n'est pas bâtie.
static func level_of(port: Port, extension: int, goods: int, index: int) -> int:
	if extension == NONE:
		return 0
	if extension == MILL:
		return port.mill_level if is_allowed(MILL, goods, index) else 0
	if extension == BAKERY:
		return port.bakery_level if is_allowed(BAKERY, goods, index) else 0
	if extension == INDIGO_WORKS:
		return port.indigo_level if is_allowed(INDIGO_WORKS, goods, index) else 0
	if extension == RUNNERS:
		return port.runners_level if is_allowed(RUNNERS, goods, index) else 0
	if extension == WATER_SAW:
		return port.building_saws[index] if is_allowed(WATER_SAW, goods, index) else 0
	if extension == NURSERY:
		return port.building_nurseries[index] if is_allowed(NURSERY, goods, index) else 0
	if extension == SCHOOL:
		return port.building_schools[index] if is_allowed(SCHOOL, goods, index) else 0
	if extension == CARPENTRY:
		return port.building_carpentries[index] if is_allowed(CARPENTRY, goods, index) else 0
	return port.reserve_levels.get(goods, 0) if index < 0 else port.building_reserves[index]


## Niveau de ce qui accélère cette exploitation : le moulin d'un champ, la scie à eau d'une
## scierie. 0 pour les autres.
static func speed_level(port: Port, goods: int, index: int) -> int:
	return level_of(port, WATER_SAW if goods == Goods.WOOD else MILL, goods, index)
