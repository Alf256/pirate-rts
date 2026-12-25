class_name Building
extends RefCounted
## Bâtiments qu'une unité de colons peut ajouter à son port.

enum { WAREHOUSE, SHIPYARD, TOWER, HOUSE, DISTILLERY, CLOTH_WORKSHOP, POWDER_MILL }

const NONE: int = -1
const ALL: Array[int] = [
	WAREHOUSE, SHIPYARD, TOWER, HOUSE, DISTILLERY, CLOTH_WORKSHOP, POWDER_MILL,
]
## Ce que fabriquent les bâtiments de raffinage.
const PRODUCTS: Dictionary[int, int] = {
	DISTILLERY: Goods.RUM,
	CLOTH_WORKSHOP: Goods.CLOTH,
	POWDER_MILL: Goods.GUNPOWDER,
}
const NAMES: Dictionary[int, String] = {
	WAREHOUSE: "Entrepôt",
	SHIPYARD: "Chantier naval",
	TOWER: "Tour",
	HOUSE: "Maison",
	DISTILLERY: "Distillerie",
	CLOTH_WORKSHOP: "Atelier de toile",
	POWDER_MILL: "Poudrière",
}
