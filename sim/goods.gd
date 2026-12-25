class_name Goods
extends RefCounted
## Les dix ressources. Sans consigne, les colons d'un port récoltent la première
## de cette liste qu'ils ont à portée : ce qui s'exporte passe avant, puis le bois.

enum { GOLD, SPICES, FURS, RUM, WOOD, FOOD, STONE, CLOTH, GUNPOWDER, WHALE_OIL }

## Aucune ressource : cale vide, ou ordre qui n'en demande pas.
const NONE: int = -1
const ALL: Array[int] = [GOLD, SPICES, FURS, RUM, WOOD, FOOD, STONE, CLOTH, GUNPOWDER, WHALE_OIL]
## Les îles les donnent. L'huile vient des baleines, les autres se fabriquent dans un port.
const NATURAL: Array[int] = [GOLD, SPICES, FURS, WOOD, FOOD, STONE]
## L'Europe les achète. Les autres servent seulement au port.
const EXPORTED: Array[int] = [GOLD, SPICES, FURS, RUM, WHALE_OIL]


static func is_natural(goods: int) -> bool:
	return goods in NATURAL


static func is_exportable(goods: int) -> bool:
	return goods in EXPORTED


## Ce qu'un camp peut se procurer sans voler. Les pirates prennent aux autres ce qui
## s'exporte, sauf le rhum, qu'ils distillent, et l'huile, qu'ils chassent.
static func can_obtain(faction: int, goods: int) -> bool:
	return goods in ALL and (
		Faction.is_merchant(faction) or not is_exportable(goods) or not is_natural(goods)
	)


static func can_harvest(faction: int, goods: int) -> bool:
	return is_natural(goods) and can_obtain(faction, goods)
