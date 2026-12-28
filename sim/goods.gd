class_name Goods
extends RefCounted
## Les onze ressources, celles qui s'exportent d'abord.

enum { GOLD, SPICES, FURS, RUM, WOOD, FOOD, STONE, CLOTH, GUNPOWDER, WHALE_OIL, INDIGO }

## Aucune ressource : cale vide, ou ordre qui n'en demande pas.
const NONE: int = -1
## Le bonheur des Indigènes : il se paie comme une ressource, mais ne se stocke ni ne se
## transporte. Voir `Happiness`.
const HAPPINESS: int = 100
const ALL: Array[int] = [GOLD, SPICES, FURS, RUM, WOOD, FOOD, STONE, CLOTH, GUNPOWDER, WHALE_OIL, INDIGO]
## Les îles les donnent. L'huile vient des baleines, l'indigo d'une
## indigoterie, les autres se fabriquent dans un port.
const NATURAL: Array[int] = [GOLD, SPICES, FURS, WOOD, FOOD, STONE]
## L'Europe les achète. Les autres servent seulement au port.
const EXPORTED: Array[int] = [GOLD, SPICES, FURS, RUM, WHALE_OIL, INDIGO]
## Plusieurs cargaisons tiennent dans une place de cale : voir `Balance.units_per_hold`.
const BULK: Array[int] = [WOOD, FOOD, STONE]
## Ce que les Indigènes tirent de leur île. Ils volent le reste et ne fabriquent rien : leur
## gibier sert à dresser des ouistitis (`Troop`).
const ISLANDER_GOODS: Array[int] = [WOOD, FOOD, STONE]


static func is_natural(goods: int) -> bool:
	return goods in NATURAL


static func is_exportable(goods: int) -> bool:
	return goods in EXPORTED


## Ce qu'un camp peut se procurer sans voler. Les pirates prennent aux autres ce qui
## s'exporte, sauf le rhum, qu'ils distillent, et l'huile, qu'ils chassent. Seuls les
## Français savent faire l'indigo.
static func can_obtain(faction: int, goods: int) -> bool:
	if goods == INDIGO:
		return faction == Faction.FRENCH
	if faction == Faction.ISLANDER:
		return goods in ISLANDER_GOODS or goods == HAPPINESS
	return goods in ALL and (
		Faction.is_merchant(faction) or not is_exportable(goods) or not is_natural(goods)
	)


static func can_harvest(faction: int, goods: int) -> bool:
	return is_natural(goods) and can_obtain(faction, goods)
