class_name GoodsNames
extends RefCounted

const NAMES: Dictionary[int, String] = {
	Goods.WOOD: "Bois",
	Goods.STONE: "Pierre",
	Goods.FOOD: "Nourriture",
	Goods.FURS: "Fourrures",
	Goods.GOLD: "Or",
	Goods.SPICES: "Épices",
	Goods.RUM: "Rhum",
	Goods.CLOTH: "Toile",
	Goods.GUNPOWDER: "Poudre noire",
	Goods.WHALE_OIL: "Huile de baleine",
	Goods.INDIGO: "Indigo",
	Goods.HAPPINESS: "Bonheur",
}
## Noms qui changent après un nombre : un seul, puis plusieurs.
const COUNTED: Dictionary[int, Array] = {
	Goods.STONE: ["pierre", "pierres"],
	Goods.FURS: ["fourrure", "fourrures"],
	Goods.SPICES: ["épice", "épices"],
	Goods.CLOTH: ["toile", "toiles"],
}


## « 2 pierres »
static func counted(goods: int, count: int) -> String:
	var unit: String = NAMES[goods].to_lower()
	if COUNTED.has(goods):
		unit = COUNTED[goods][mini(count, 2) - 1]
	return "%d %s" % [count, unit]
