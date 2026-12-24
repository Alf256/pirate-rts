class_name Goods
extends RefCounted
## Ressources des îles. Sans consigne, les colons d'un port récoltent la première
## de cette liste qu'ils ont à portée : ce qui s'exporte passe avant.

enum { GOLD, FURS, RUM, WOOD }

## Aucune ressource : cale vide, ou ordre qui n'en demande pas.
const NONE: int = -1
const ALL: Array[int] = [GOLD, FURS, RUM, WOOD]


## Le bois sert seulement à construire.
static func is_exportable(goods: int) -> bool:
	return goods in ALL and goods != WOOD


## Les pirates volent ce qui s'exporte : ils ne récoltent que du bois.
static func can_harvest(faction: int, goods: int) -> bool:
	return goods == WOOD or Faction.is_merchant(faction)
